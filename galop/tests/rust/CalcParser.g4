parser grammar CalcParser;

options { tokenVocab = CalcLexer; }

expr : INT (PLUS INT)* ;
