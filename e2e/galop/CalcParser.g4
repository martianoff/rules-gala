parser grammar CalcParser;

options { tokenVocab = CalcLexer; }

prog : expr EOF ;
expr : INT ((PLUS | MINUS) INT)* ;
