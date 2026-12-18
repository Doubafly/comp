//tp7 complet
grammar Rationnel;

@header { import java.util.*; }

@members {
    StringBuilder code = new StringBuilder();
    int labelCount = 0;
    Map<String,Integer> varAddr = new HashMap<>();
    Map<String,String> varType = new HashMap<>();
    int nextAddr = 14;

    void emit(String s){ code.append(s).append("\n"); }
    String fresh(String b){ return b + "_" + (labelCount++); }
    void finish(){ emit("HALT"); System.out.print(code.toString()); }

    int alloc(String id, String t){
        int a = nextAddr;
        varAddr.put(id,a);
        varType.put(id,t);
        nextAddr += t.equals("rationnel") ? 2 : 1;
        return a;
    }

    void add(){
      emit("ALLOC 4"); // 0..3 locaux

      // gauche
      emit("PUSHG 12"); emit("STOREL 0");
      emit("PUSHG 13"); emit("STOREL 1");

      // droite
      emit("PUSHG 12"); emit("STOREL 2");
      emit("PUSHG 13"); emit("STOREL 3");

      // num = a*d + c*b
      emit("PUSHL 0"); emit("PUSHL 3"); emit("MUL");
      emit("PUSHL 2"); emit("PUSHL 1"); emit("MUL");
      emit("ADD"); emit("STOREG 12");

      // den = b*d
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

      emit("PUSHL 0"); emit("PUSHL 2"); emit("MUL");
      emit("STOREG 12");

      emit("PUSHL 1"); emit("PUSHL 3"); emit("MUL");
      emit("STOREG 13");

      emit("FREE 4");
    }
    void div(){
      emit("ALLOC 4");

      emit("PUSHG 12"); emit("STOREL 0");
      emit("PUSHG 13"); emit("STOREL 1");
      emit("PUSHG 12"); emit("STOREL 2");
      emit("PUSHG 13"); emit("STOREL 3");

      emit("PUSHL 0"); emit("PUSHL 3"); emit("MUL");
      emit("STOREG 12");

      emit("PUSHL 1"); emit("PUSHL 2"); emit("MUL");
      emit("STOREG 13");

      emit("FREE 4");
    }
}

program : varDecl* stmt* EOF { finish(); } ;

varDecl
 : type ids+=ID (',' ids+=ID)* ';'
 
 | type ID '=' expr ';'
   {
     int a=alloc($ID.text,$type.text);
     if($type.text.equals("rationnel")){
       emit("PUSHG 12"); emit("STOREG "+a);
       emit("PUSHG 13"); emit("STOREG "+(a+1));
     } else if($type.text.equals("int")){
       emit("PUSHG 12"); emit("STOREG "+a);
     } else {
       emit("PUSHG 8"); emit("STOREG "+a);
     }
   }
 ;

type : 'int' | 'rationnel' | 'bool' ;

stmt
 : 'Afficher' '(' expr ')' ';'
   { emit("PUSHG 12"); emit("WRITE"); emit("PUSHG 13"); emit("WRITE"); }
 | ID '=' expr ';'
   {
     int a=varAddr.get($ID.text);
     String t=varType.get($ID.text);
     if(t.equals("rationnel")){
       emit("PUSHG 12"); emit("STOREG "+a);
       emit("PUSHG 13"); emit("STOREG "+(a+1));
     } else if(t.equals("int")){
       emit("PUSHG 12"); emit("STOREG "+a);
     } else {
       emit("PUSHG 8"); emit("STOREG "+a);
     }
   }
 | conditional
 | loop
 | block
 ;

block : '{' stmt* '}' ;

conditional
locals [ String Lelse, String Lend ]
 : exprCondition
   {
     $Lelse = fresh("ELSE");
     $Lend  = fresh("ENDIF");
     emit("PUSHG 8");
     emit("JUMPF " + $Lelse);
   }
   '?' stmt
   {
     emit("JUMP " + $Lend);
     emit("LABEL " + $Lelse);
   }
   ( ':' stmt )?
   { emit("LABEL " + $Lend); }
 ;

//  BOUCLES 
loop
locals [ String L, String E, int a ]
 : 'Pour' ID '=' expr '.' expr 'Faire'
   {
     $a = varAddr.get($ID.text);
     emit("PUSHG 12"); emit("STOREG " + $a);
     $L = fresh("FOR"); $E = fresh("END");
     emit("LABEL " + $L);
     emit("PUSHG " + $a);
     emit("PUSHG 12");
     emit("SUP");
     emit("JUMPF " + $E);
   }
   stmt
   {
     emit("PUSHG " + $a);
     emit("PUSHI 1"); emit("ADD"); emit("STOREG " + $a);
     emit("JUMP " + $L);
     emit("LABEL " + $E);
   }
 | 'Repeter'
   {
     $L = fresh("REP");
     emit("LABEL " + $L);
   }
   stmt 'Jusque' exprCondition
   {
     emit("PUSHG 8"); emit("JUMPF " + $L);
   }
 ;

// EXPRESSIONS 
exprCondition
 : addExpr relOp addExpr
   {
     emit("PUSHG 0"); emit("PUSHG 2");
     switch($relOp.text){
       case "==": emit("EQUAL"); break;
       case "!=": emit("NEQ"); break;
       case "<":  emit("INF"); break;
       case ">":  emit("SUP"); break;
     }
     emit("STOREG 8");
   }
 | 'true'  { emit("PUSHI 1"); emit("STOREG 8"); }
 | 'false' { emit("PUSHI 0"); emit("STOREG 8"); }
 ;

relOp : '==' | '!=' | '<' | '>' ;

expr : addExpr ;
addExpr
 : mulExpr
   (
     '+' mulExpr
     {
       // sauvegarde gauche
       emit("PUSHG 12"); emit("STOREG 0");
       emit("PUSHG 13"); emit("STOREG 1");

       // sauvegarde droite
       emit("PUSHG 12"); emit("STOREG 2");
       emit("PUSHG 13"); emit("STOREG 3");

       add();
     }
   | '-' mulExpr
     {
       emit("PUSHG 12"); emit("STOREG 0");
       emit("PUSHG 13"); emit("STOREG 1");

       emit("PUSHG 12"); emit("STOREG 2");
       emit("PUSHG 13"); emit("STOREG 3");

       sub();
     }
   )*
 ;


mulExpr
 : unary
   (
     '*' unary
     {
       emit("PUSHG 12"); emit("STOREG 0");
       emit("PUSHG 13"); emit("STOREG 1");

       emit("PUSHG 12"); emit("STOREG 2");
       emit("PUSHG 13"); emit("STOREG 3");

       mul();
     }
   | '/' unary
     {
       emit("PUSHG 12"); emit("STOREG 0");
       emit("PUSHG 13"); emit("STOREG 1");

       emit("PUSHG 12"); emit("STOREG 2");
       emit("PUSHG 13"); emit("STOREG 3");

       div();
     }
   )*
 ;


unary
 : '-' unary { emit("PUSHG 12"); emit("PUSHI 0"); emit("SUB"); emit("STOREG 12"); }
 | primary
 ;

primary
 : INT { emit("PUSHI " + $INT.text); emit("STOREG 12"); emit("PUSHI 1"); emit("STOREG 13"); }
 | RAT { String[]p=$RAT.text.split("/"); emit("PUSHI " + p[0]); emit("STOREG 12"); emit("PUSHI " + p[1]); emit("STOREG 13"); }
 | ID  {
     int a=varAddr.get($ID.text);
     if(varType.get($ID.text).equals("rationnel")){
       emit("PUSHG " + a); emit("STOREG 12");
       emit("PUSHG " + (a+1)); emit("STOREG 13");
     } else {
       emit("PUSHG " + a); emit("STOREG 12"); emit("PUSHI 1"); emit("STOREG 13");
     }
   }
 | '(' expr ')'
 ;

RAT:[0-9]+'/'[0-9]+;
INT:[0-9]+;
ID:[a-zA-Z_][a-zA-Z_0-9]*;
WS:[ \t\r\n]+->skip;
