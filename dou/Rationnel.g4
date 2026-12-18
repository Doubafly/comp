grammar Rationnel;
// j'ai pas fini mais la fonction qui fonctionne bien est dans test.txt
@header {
import java.util.*;
}

@members {
String currentFunction = null;
StringBuilder code = new StringBuilder();
int labelCount = 0;

class FunInfo {
  String retType;
  List<String> paramTypes = new ArrayList<>();
}

Map<String,FunInfo> functions = new HashMap<>();

Map<String,Integer> varAddr = new HashMap<>();
Map<String,String> varType = new HashMap<>();

int nextLocal = 0;


void emit(String s){ code.append(s).append("\n"); }
String fresh(String b){ return b + "_" + (labelCount++); }
void finish(){ emit("HALT"); System.out.print(code.toString()); }


void add(){
  emit("ALLOC 4");
  emit("PUSHG 12"); emit("STOREL 0");
  emit("PUSHG 13"); emit("STOREL 1");
  emit("PUSHG 12"); emit("STOREL 2");
  emit("PUSHG 13"); emit("STOREL 3");

  emit("PUSHL 0"); emit("PUSHL 3"); emit("MUL");
  emit("PUSHL 2"); emit("PUSHL 1"); emit("MUL");
  emit("ADD"); emit("STOREG 12");

  emit("PUSHL 1"); emit("PUSHL 3"); emit("MUL");
  emit("STOREG 13");
  emit("FREE 4");
}

void sub(){
  emit("ALLOC 4");
  emit("PUSHG 12"); emit("STOREL 0");
  emit("PUSHG 13"); emit("STOREL 1");
  emit("PUSHG 12"); emit("STOREL 2");
  emit("PUSHG 13"); emit("STOREL 3");

  emit("PUSHL 0"); emit("PUSHL 3"); emit("MUL");
  emit("PUSHL 2"); emit("PUSHL 1"); emit("MUL");
  emit("SUB"); emit("STOREG 12");

  emit("PUSHL 1"); emit("PUSHL 3"); emit("MUL");
  emit("STOREG 13");
  emit("FREE 4");
}

void mul(){
  emit("ALLOC 4");
  emit("PUSHG 12"); emit("STOREL 0");
  emit("PUSHG 13"); emit("STOREL 1");
  emit("PUSHG 12"); emit("STOREL 2");
  emit("PUSHG 13"); emit("STOREL 3");

  emit("PUSHL 0"); emit("PUSHL 2"); emit("MUL"); emit("STOREG 12");
  emit("PUSHL 1"); emit("PUSHL 3"); emit("MUL"); emit("STOREG 13");
  emit("FREE 4");
}

void div(){
  emit("ALLOC 4");
  emit("PUSHG 12"); emit("STOREL 0");
  emit("PUSHG 13"); emit("STOREL 1");
  emit("PUSHG 12"); emit("STOREL 2");
  emit("PUSHG 13"); emit("STOREL 3");

  emit("PUSHL 0"); emit("PUSHL 3"); emit("MUL"); emit("STOREG 12");
  emit("PUSHL 1"); emit("PUSHL 2"); emit("MUL"); emit("STOREG 13");
  emit("FREE 4");
}

}


program
 : functionDecl+ EOF { finish(); }
 ;


functionDecl
 : type ID '(' params? ')'
   {
     currentFunction = $ID.text;

     FunInfo f = new FunInfo();
     f.retType = $type.text;
     functions.put(currentFunction, f);

     emit("LABEL " + currentFunction);
     varAddr.clear();
     varType.clear();
     nextLocal = 0;
   }
   block
 ;



params
 : param (',' param)*
 ;

param
 : type ID
   {
     varAddr.put($ID.text, nextLocal);
     varType.put($ID.text, $type.text);
     functions.get(currentFunction).paramTypes.add($type.text);
     nextLocal += ($type.text.equals("rationnel") ? 2 : 1);
   }
 ;



block
 : '{' stmt* '}'
 ;

stmt
 : 'retourner' expr ';' { emit("RETURN"); }
 | 'Afficher' '(' expr ')' ';'
   { emit("PUSHG 12"); emit("WRITE"); }
 | ID '=' expr ';'
   {
     int a = varAddr.get($ID.text);
     if(varType.get($ID.text).equals("rationnel")){
       emit("PUSHG 12"); emit("STOREL "+a);
       emit("PUSHG 13"); emit("STOREL "+(a+1));
     } else {
       emit("PUSHG 12"); emit("STOREL "+a);
     }
   }
 ;



expr : addExpr ;

addExpr
 : mulExpr
   (
     '+' mulExpr { add(); }
   | '-' mulExpr { sub(); }
   )*
 ;

mulExpr
 : unary
   (
     '*' unary { mul(); }
   | '/' unary { div(); }
   )*
 ;

unary
 : '-' unary { emit("PUSHG 12"); emit("PUSHI 0"); emit("SUB"); emit("STOREG 12"); }
 | primary
 ;

primary
 : INT
   { emit("PUSHI "+$INT.text); emit("STOREG 12"); emit("PUSHI 1"); emit("STOREG 13"); }
 | ID '(' args? ')'
   {
     emit("CALL "+$ID.text);
   }
 | ID
   {
     int a = varAddr.get($ID.text);
     if(varType.get($ID.text).equals("rationnel")){
       emit("PUSHL "+a); emit("STOREG 12");
       emit("PUSHL "+(a+1)); emit("STOREG 13");
     } else {
       emit("PUSHL "+a); emit("STOREG 12");
       emit("PUSHI 1"); emit("STOREG 13");
     }
   }
 | '(' expr ')'
 ;

args
 : expr (',' expr)*
 ;


type : 'int' | 'rationnel' ;

INT : [0-9]+ ;
ID  : [a-zA-Z_][a-zA-Z_0-9]* ;
WS  : [ \t\r\n]+ -> skip ;
