grammar Calculette;

@header { import java.util.*; }

@members {
    StringBuilder code = new StringBuilder();
    int labelCount = 0;

    Map<String,Integer> globalAddr = new HashMap<>();
    Map<String,String>  globalType = new HashMap<>();
    int nextAddr = 14;

    Map<String,Integer> localAddr = new HashMap<>();
    Map<String,String>  localType = new HashMap<>();

    class FunInfo {
        String retType;
        List<String> paramTypes = new ArrayList<>();
        int resultAddr;
    }
    Map<String,FunInfo> functions = new HashMap<>();
    String currentFunction = null;
    Stack<FunInfo> pendingFuncs = new Stack<>();

    void emit(String s){ code.append(s).append("\n"); }
    String fresh(String b){ return b + "_" + (labelCount++); }

    void finish(){
      StringBuilder out = new StringBuilder();
      if (functions.containsKey("main")) {
          out.append("CALL main\n");
      }
      out.append("HALT\n");
      out.append(code);                 // ← les corps de fonctions viennent APRÈS
      System.out.print(out.toString());
    }

    int allocGlobal(String id, String t){
        int a = nextAddr;
        globalAddr.put(id, a);
        globalType.put(id, t);
        nextAddr += t.equals("flottant") ? 2 : 1;
        return a;
    }

    int allocLocal(String id, String t){
        int a = nextAddr;
        localAddr.put(id, a);
        localType.put(id, t);
        nextAddr += t.equals("flottant") ? 2 : 1;
        return a;
    }

    Integer lookupAddr(String id){
        if (localAddr.containsKey(id)) return localAddr.get(id);
        return globalAddr.get(id);
    }
    String lookupType(String id){
        if (localType.containsKey(id)) return localType.get(id);
        return globalType.get(id);
    }

    String relOpCode(String op){
        switch(op){
            case "<":  return "INF";
            case "<=": return "INFEQ";
            case ">":  return "SUP";
            case ">=": return "SUPEQ";
            case "==": return "EQUAL";
            case "<>": return "NEQ";
        }
        return "EQUAL";
    }
}

program
 : functionDecl* varDecl* stmt* EOF { finish(); }
 ;

functionDecl
 : type ID
   {
     currentFunction = $ID.text;
     FunInfo f = new FunInfo();
     f.retType    = $type.text;
     f.resultAddr = nextAddr++;       // résultat AVANT les params
     functions.put(currentFunction, f);
     localAddr.clear();
     localType.clear();
     emit("LABEL " + currentFunction);
   }
   '(' params? ')'
   block
   { emit("RETURN"); currentFunction = null; }
 ;

params : param (',' param)* ;

param
 : type ID
   {
     FunInfo f = functions.get(currentFunction);
     int idx = f.paramTypes.size();
     if (idx >= 2)
         System.err.println("Trop de parametres (max 2 en Q5.7) : " + $ID.text);
     f.paramTypes.add($type.text);
     int addr = f.resultAddr + 1 + idx;    // params après le résultat
     localAddr.put($ID.text, addr);
     localType.put($ID.text, $type.text);
     nextAddr = addr + ($type.text.equals("flottant") ? 2 : 1);
   }
 ;

varDecl
 : type ids+=ID (',' ids+=ID)* ';'
   {
     if (currentFunction != null) {
       for (Token id : $ids) allocLocal(id.getText(), $type.text);
     } else {
       for (Token id : $ids) allocGlobal(id.getText(), $type.text);
     }
   }
 ;

type : 'entier' | 'bool' | 'flottant' ;

stmt
 : 'Afficher' '(' expr ')' ';' { emit("WRITE"); }
 | ID '=' expr ';'
   {
     Integer a = lookupAddr($ID.text);
     String  t = lookupType($ID.text);
     if (a == null || t == null)
         System.err.println("Variable inconnue : " + $ID.text);
     else {
         if (!t.equals($expr.ty))
             System.err.println("Type incompatible : " + $ID.text);
         emit("STOREG " + a);
     }
   }
 | 'retourner' expr ';'
   {
     if (currentFunction == null) {
         System.err.println("retourner hors d'une fonction");
     } else {
         FunInfo f = functions.get(currentFunction);
         if (!f.retType.equals($expr.ty))
             System.err.println("Type de retour incompatible : " + $expr.ty
                                + " (attendu " + f.retType + ")");
         emit("STOREG " + f.resultAddr);
         emit("RETURN");
     }
   }
 | conditional
 | loop
 | block
 ;

block : '{' varDecl* stmt* '}' ;

expr returns [String ty] : e=orExpr { $ty = $e.ty; } ;

orExpr  returns [String ty]
 : e1=andExpr { $ty = $e1.ty; }
   ( 'ou' e2=andExpr { emit("OR"); $ty = "bool"; } )* ;
andExpr returns [String ty]
 : e1=notExpr { $ty = $e1.ty; }
   ( 'et' e2=notExpr { emit("AND"); $ty = "bool"; } )* ;
notExpr returns [String ty]
 : 'non' e1=notExpr { emit("NOT"); $ty = "bool"; }
 | e2=relExpr { $ty = $e2.ty; } ;
relExpr returns [String ty]
 : e1=addExpr { $ty = $e1.ty; }
   ( op=relOp e2=addExpr { emit(relOpCode($op.text)); $ty = "bool"; } )? ;
relOp : '<' | '<=' | '>' | '>=' | '==' | '<>' ;
addExpr returns [String ty]
 : e1=mulExpr { $ty = $e1.ty; }
   ( '+' e2=mulExpr { emit("ADD"); $ty = $e1.ty; }
   | '-' e2=mulExpr { emit("SUB"); $ty = $e1.ty; } )* ;
mulExpr returns [String ty]
 : e1=unary { $ty = $e1.ty; }
   ( '*' e2=unary { emit("MUL"); $ty = $e1.ty; }
   | '/' e2=unary { emit("DIV"); $ty = $e1.ty; } )* ;
unary returns [String ty]
 : '-' { emit("PUSHI 0"); } e1=unary { emit("SUB"); $ty = $e1.ty; }
 | e2=primary { $ty = $e2.ty; } ;

primary returns [String ty]
 : INT   { emit("PUSHI " + $INT.text); $ty = "entier"; }
 | FLOAT { emit("PUSHF " + $FLOAT.text); $ty = "flottant"; }
 | 'true'  { emit("PUSHI 1"); $ty = "bool"; }
 | 'false' { emit("PUSHI 0"); $ty = "bool"; }
 | 'lire' '(' ')' { emit("READ"); $ty = "entier"; }
 | ID '('
   { pendingFuncs.push(functions.get($ID.text)); }
   args ')'
   {
     FunInfo f = pendingFuncs.pop();
     if (f == null) {
         System.err.println("Fonction inconnue : " + $ID.text);
         $ty = "entier";
     } else {
         int argc = $args.count;
         if (argc != f.paramTypes.size()) {
             System.err.println("Mauvais nombre d'arguments pour " + $ID.text
                                + " : " + argc + " au lieu de " + f.paramTypes.size());
         } else {
             for (int i = 0; i < f.paramTypes.size(); i++) {
                 if (!f.paramTypes.get(i).equals($args.types.get(i)))
                     System.err.println("Argument " + (i+1) + " de " + $ID.text
                                        + " : " + $args.types.get(i)
                                        + " au lieu de " + f.paramTypes.get(i));
             }
         }
         emit("CALL " + $ID.text);
         emit("PUSHG " + f.resultAddr);
         $ty = f.retType;
     }
   }
 | ID
   {
     Integer a = lookupAddr($ID.text);
     if (a == null) {
         System.err.println("Variable inconnue : " + $ID.text);
         $ty = "entier";
     } else {
         emit("PUSHG " + a);
         $ty = lookupType($ID.text);
     }
   }
 | '(' e1=expr ')' { $ty = $e1.ty; }
 ;

args returns [ int count, List<String> types ]
@init { $types = new ArrayList<>(); $count = 0; }
 : ( e=expr {
       $count++;
       $types.add($e.ty);
       if (!pendingFuncs.isEmpty() && pendingFuncs.peek() != null
           && $count-1 < pendingFuncs.peek().paramTypes.size())
           emit("STOREG " + (pendingFuncs.peek().resultAddr + 1 + ($count - 1)));
     }
     ( ',' e2=expr {
         $count++;
         $types.add($e2.ty);
         if (!pendingFuncs.isEmpty() && pendingFuncs.peek() != null
             && $count-1 < pendingFuncs.peek().paramTypes.size())
             emit("STOREG " + (pendingFuncs.peek().resultAddr + 1 + ($count - 1)));
       } )*
   )?
 ;

conditional
locals [ String Lelse, String Lend ]
 : e=expr
   {
     if (!"bool".equals($e.ty))
         System.err.println("Condition non booleenne dans ?");
     $Lelse = fresh("ELSE"); $Lend = fresh("ENDIF");
     emit("JUMPF " + $Lelse);
   }
   '?' s1=stmt
   { emit("JUMP " + $Lend); emit("LABEL " + $Lelse); }
   ( ':' s2=stmt )?
   { emit("LABEL " + $Lend); }
 ;

loop
locals [ String L, String E, Integer a, int tmp ]
 : 'Pour' ID '=' e1=expr '..' e2=expr 'Faire'
   {
     $a = lookupAddr($ID.text);
     if ($a == null) System.err.println("Index inconnu : " + $ID.text);
     else if (!"entier".equals(lookupType($ID.text)))
         System.err.println("Index non entier : " + $ID.text);
     $tmp = nextAddr++;
     emit("STOREG " + $tmp);
     emit("STOREG " + $a);
     $L = fresh("FOR"); $E = fresh("END");
     emit("LABEL " + $L);
     emit("PUSHG " + $a);
     emit("PUSHG " + $tmp);
     emit("INFEQ");
     emit("JUMPF " + $E);
   }
   s=stmt
   {
     emit("PUSHG " + $a);
     emit("PUSHI 1");
     emit("ADD");
     emit("STOREG " + $a);
     emit("JUMP " + $L);
     emit("LABEL " + $E);
   }
 | 'Repeter'
   { $L = fresh("REP"); emit("LABEL " + $L); }
   s=stmt
   'Jusque' e=expr
   {
     if (!"bool".equals($e.ty))
         System.err.println("Condition du Repeter non booleenne");
     emit("JUMPF " + $L);
   }
   ';'?
 ;

INT   : [0-9]+ ;
FLOAT : [0-9]+ '.' [0-9]+ ;
ID    : [a-zA-Z_][a-zA-Z_0-9]* ;
WS    : [ \t\r\n]+ -> skip ;