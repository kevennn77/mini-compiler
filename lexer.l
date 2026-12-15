%{
/*
 * Complete String Compiler - Lexer (Final Merged Version)
 * Includes all string operations + case conversion + pattern manipulation
 * + palindrome checking + vowel/consonant counting
 */

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "y.tab.h"

int line_num = 1;
int col_num = 1;
int error_count = 0;

void update_col(int len);
void print_error(const char* msg, const char* text);
%}

%option noyywrap

%%

    /* Data Types */
"string"        { update_col(yyleng); return STRING_TYPE; }
"int"           { update_col(yyleng); return INT_TYPE; }
"bool"          { update_col(yyleng); return BOOL_TYPE; }

    /* Control Flow */
"if"            { update_col(yyleng); return IF; }
"else"          { update_col(yyleng); return ELSE; }
"while"         { update_col(yyleng); return WHILE; }
"for"           { update_col(yyleng); return FOR; }
"exit"          { update_col(yyleng); return EXIT; }
"help"          { update_col(yyleng); return HELP; }

    /* I/O */
"print"         { update_col(yyleng); return PRINT; }
"println"       { update_col(yyleng); return PRINTLN; }
"input"         { update_col(yyleng); return INPUT; }

    /* Boolean Literals */
"true"          { update_col(yyleng); yylval.ival = 1; return BOOL_LITERAL; }
"false"         { update_col(yyleng); yylval.ival = 0; return BOOL_LITERAL; }

    /* String Operations */
"concat"        { update_col(yyleng); return CONCAT; }
"length"        { update_col(yyleng); return LENGTH; }
"substring"     { update_col(yyleng); return SUBSTRING; }
"substr"        { update_col(yyleng); return SUBSTRING; }
"reverse"       { update_col(yyleng); return REVERSE; }
"palindrome"    { update_col(yyleng); return PALINDROME; }
"isPalindrome"  { update_col(yyleng); return PALINDROME; }
"charAt"        { update_col(yyleng); return CHARAT; }
"indexOf"       { update_col(yyleng); return INDEXOF; }
"replace"       { update_col(yyleng); return REPLACE; }

    /* String Pattern Manipulation */
"rotate"        { update_col(yyleng); return ROTATE; }
"shuffle"       { update_col(yyleng); return SHUFFLE; }

    /* Vowel and Consonant Counting - Teammate's feature */
"countVowels"       { update_col(yyleng); return COUNT_VOWELS; }
"countConsonants"   { update_col(yyleng); return COUNT_CONSONANTS; }
"countVC"           { update_col(yyleng); return COUNT_VC; }
"vowelCount"        { update_col(yyleng); return COUNT_VOWELS; }
"consonantCount"    { update_col(yyleng); return COUNT_CONSONANTS; }

    /* Case Conversion Operations */
"toUpper"       { update_col(yyleng); return TO_UPPER; }
"toLower"       { update_col(yyleng); return TO_LOWER; }
"capitalize"    { update_col(yyleng); return CAPITALIZE; }
"toUpperFirst"  { update_col(yyleng); return TO_UPPER_FIRST; }
"swapCase"      { update_col(yyleng); return SWAP_CASE; }

    /* Operators */
"=="            { update_col(yyleng); return EQ; }
"!="            { update_col(yyleng); return NEQ; }
"<="            { update_col(yyleng); return LE; }
">="            { update_col(yyleng); return GE; }
"&&"            { update_col(yyleng); return AND; }
"||"            { update_col(yyleng); return OR; }
"="             { update_col(yyleng); return ASSIGN; }
"+"             { update_col(yyleng); return PLUS; }
"-"             { update_col(yyleng); return MINUS; }
"*"             { update_col(yyleng); return MULTIPLY; }
"/"             { update_col(yyleng); return DIVIDE; }
"%"             { update_col(yyleng); return MODULO; }
"<"             { update_col(yyleng); return LT; }
">"             { update_col(yyleng); return GT; }
"!"             { update_col(yyleng); return NOT; }

    /* Delimiters */
"("             { update_col(yyleng); return LPAREN; }
")"             { update_col(yyleng); return RPAREN; }
"{"             { update_col(yyleng); return LBRACE; }
"}"             { update_col(yyleng); return RBRACE; }
"["             { update_col(yyleng); return LBRACKET; }
"]"             { update_col(yyleng); return RBRACKET; }
";"             { update_col(yyleng); return SEMICOLON; }
","             { update_col(yyleng); return COMMA; }

    /* String Literal */
\"([^\"\\\n]|\\.)*\" {
    update_col(yyleng);
    int len = strlen(yytext);
    char* s = (char*)malloc(len - 1);
    if (!s) {
        fprintf(stderr, "Error: Memory allocation failed\n");
        exit(1);
    }
    strncpy(s, yytext + 1, len - 2);
    s[len - 2] = '\0';
    yylval.sval = s;
    return STRING_LITERAL;
}

    /* Unterminated String Error */
\"([^\"\\\n]|\\.)*$ {
    print_error("Unterminated string literal", yytext);
    update_col(yyleng);
}

    /* Integer Literal */
[0-9]+ {
    update_col(yyleng);
    yylval.ival = atoi(yytext);
    return INT_LITERAL;
}

    /* Identifier */
[a-zA-Z_][a-zA-Z0-9_]* {
    update_col(yyleng);
    if (yyleng > 64) {
        print_error("Identifier too long", yytext);
    }
    yylval.sval = strdup(yytext);
    return IDENTIFIER;
}

    /* Comments */
"//".*          { update_col(yyleng); }
"/*"([^*]|\*+[^*/])*\*+"/" {
    for (int i = 0; i < yyleng; i++) {
        if (yytext[i] == '\n') {
            line_num++;
            col_num = 1;
        } else {
            col_num++;
        }
    }
}

    /* Whitespace */
[ \t]           { update_col(yyleng); }
\n              { line_num++; col_num = 1; }
\r\n            { line_num++; col_num = 1; }

    /* Unknown Character */
. {
    fprintf(stderr, "Unexpected character: '%c' at Line %d, Col %d\n", 
            yytext[0], line_num, col_num);
    error_count++;
    update_col(yyleng);
}

%%

void update_col(int len) {
    col_num += len;
}

void print_error(const char* msg, const char* text) {
    error_count++;
    fprintf(stderr, "LEXER ERROR [Line %d, Col %d]: %s -> '%s'\n",
            line_num, col_num, msg, text);
}