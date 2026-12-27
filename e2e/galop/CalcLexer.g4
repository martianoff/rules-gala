lexer grammar CalcLexer;

PLUS  : '+' ;
MINUS : '-' ;
INT   : [0-9]+ ;
WS    : [ \t\r\n]+ -> skip ;
