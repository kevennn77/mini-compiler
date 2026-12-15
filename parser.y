%{
/*
 * Complete String Compiler - Parser (Fixed)
 */

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <ctype.h>
#include <time.h>

extern int line_num;
extern int col_num;
extern int error_count;
extern FILE* yyin;

int yylex(void);
void yyerror(const char* s);

/* Help system function declarations - ADD THESE */
void print_help_menu(void);
void print_welcome(void);

/* Runtime function declarations */
char* str_concat(const char* s1, const char* s2);
char* str_substring(const char* s, int start, int len);
int str_length(const char* s);
int str_length_no_whitespace(const char* s);
char* str_reverse(const char* s);
int str_palindrome(const char* s);
void str_palindrome_check(const char* s);
char str_charAt(const char* s, int index);
int str_indexOf(const char* s, const char* sub);
char* str_replace(const char* s, const char* old, const char* new_str);
char* str_toUpper(const char* s);
char* str_toLower(const char* s);
char* str_capitalize(const char* s);
char* str_toUpperFirst(const char* s);
char* str_swapCase(const char* s);
char* str_rotate(const char* s, int n);
char* str_shuffle(const char* s);
int str_count_vowels(const char* s);
int str_count_consonants(const char* s);
void str_count_vc(const char* s);

/* Symbol table function declarations */
#define MAX_VARS 100
typedef struct {
    char name[65];
    int type;
    int ival;
    char* sval;
    int bval;
} Variable;

Variable vars[MAX_VARS];
int var_count = 0;

Variable* find_var(const char* name);
Variable* add_var(const char* name, int type);
void set_int_var(const char* name, int val);
void set_string_var(const char* name, const char* val);
void set_bool_var(const char* name, int val);
int get_int_var(const char* name);
char* get_string_var(const char* name);
int get_bool_var(const char* name);
int get_var_type(const char* name);

/* Flag to track if random seed is initialized */
int random_initialized = 0;

/* Execution context stack for conditional execution */
#define MAX_EXEC_DEPTH 100
int exec_stack[MAX_EXEC_DEPTH];
int cond_stack[MAX_EXEC_DEPTH];  /* Store condition values for else clause access */
int exec_depth = 0;

/* Helper functions for execution context */
void push_exec(int should_execute) {
    if (exec_depth >= MAX_EXEC_DEPTH) {
        fprintf(stderr, "Error: Maximum nesting depth exceeded\n");
        exit(1);
    }
    exec_stack[exec_depth] = should_execute;
    cond_stack[exec_depth] = should_execute;  /* Store the condition value */
    exec_depth++;
}

void pop_exec(void) {
    if (exec_depth > 0) {
        exec_depth--;
    }
}

int get_last_cond(void) {
    /* Get the last popped condition value to use in else block */
    if (exec_depth > 0) {
        return cond_stack[exec_depth - 1];
    }
    return 0;
}

int should_execute(void) {
    /* If no conditional context, always execute */
    if (exec_depth == 0) return 1;
    /* Check all levels - if any is false, don't execute */
    for (int i = 0; i < exec_depth; i++) {
        if (!exec_stack[i]) return 0;
    }
    return 1;
}

%}


%union {
    int ival;
    char* sval;
    struct {
        int type;
        int ival;
        char* sval;
        int bval;
    } expr;
}

/* Tokens */
%token <sval> IDENTIFIER STRING_LITERAL
%token <ival> INT_LITERAL BOOL_LITERAL

%token STRING_TYPE INT_TYPE BOOL_TYPE
%token IF ELSE WHILE FOR EXIT HELP
%token PRINT PRINTLN INPUT

/* String Operations */
%token CONCAT SUBSTRING LENGTH REVERSE PALINDROME
%token CHARAT INDEXOF REPLACE

/* String Pattern Manipulation */
%token ROTATE SHUFFLE

/* Vowel and Consonant Counting */
%token COUNT_VOWELS COUNT_CONSONANTS COUNT_VC

/* Case Conversion */
%token TO_UPPER TO_LOWER CAPITALIZE TO_UPPER_FIRST SWAP_CASE

/* Operators */
%token ASSIGN PLUS MINUS MULTIPLY DIVIDE MODULO
%token EQ NEQ LT GT LE GE
%token AND OR NOT

/* Delimiters */
%token LPAREN RPAREN LBRACE RBRACE LBRACKET RBRACKET
%token SEMICOLON COMMA

/* Types for non-terminals */
%type <expr> any_expr
%type <sval> string_expr case_expr pattern_expr
%type <ival> int_expr bool_expr

/* Precedence */
%left OR
%left AND
%left EQ NEQ
%left LT GT LE GE
%left PLUS MINUS
%left MULTIPLY DIVIDE MODULO
%right NOT
%right UMINUS

%%

program
    : statement_list
    | /* empty */
    ;

statement_list
    : statement
    | statement_list statement
    ;

statement
    : declaration SEMICOLON
    | assignment SEMICOLON
    | print_stmt SEMICOLON
    | count_vc_stmt SEMICOLON
    | help_stmt SEMICOLON
    | if_stmt
    | while_stmt
    | exit_stmt SEMICOLON
    | LBRACE statement_list RBRACE
    | error SEMICOLON { 
        fprintf(stderr, "Invalid input format. Please check syntax.\n");
        yyclearin;
        yyerrok; 
    }
    ;

help_stmt
    : HELP {
        print_help_menu();
    }
    ;

exit_stmt
    : EXIT {
        printf("Exiting program...\n");
        exit(0);
    }
    ;

count_vc_stmt
    : COUNT_VC LPAREN string_expr RPAREN {
        str_count_vc($3);
    }
    ;

declaration
    : STRING_TYPE IDENTIFIER {
        if (should_execute()) {
            add_var($2, 1);
            printf("Declared string: %s\n", $2);
        }
    }
    | STRING_TYPE IDENTIFIER ASSIGN string_expr {
        if (should_execute()) {
            Variable* v = add_var($2, 1);
            v->sval = strdup($4);
            printf("Declared string: %s = \"%s\"\n", $2, $4);
        }
    }
    | INT_TYPE IDENTIFIER {
        if (should_execute()) {
            add_var($2, 0);
            printf("Declared int: %s\n", $2);
        }
    }
    | INT_TYPE IDENTIFIER ASSIGN int_expr {
        if (should_execute()) {
            Variable* v = add_var($2, 0);
            v->ival = $4;
            printf("Declared int: %s = %d\n", $2, $4);
        }
    }
    | BOOL_TYPE IDENTIFIER {
        if (should_execute()) {
            add_var($2, 2);
            printf("Declared bool: %s\n", $2);
        }
    }
    | BOOL_TYPE IDENTIFIER ASSIGN bool_expr {
        if (should_execute()) {
            Variable* v = add_var($2, 2);
            v->bval = $4;
            printf("Declared bool: %s = %s\n", $2, $4 ? "true" : "false");
        }
    }
    ;

assignment
    : IDENTIFIER ASSIGN string_expr {
        if (should_execute()) {
            set_string_var($1, $3);
            printf("Assigned: %s = \"%s\"\n", $1, $3);
        }
    }
    | IDENTIFIER ASSIGN int_expr {
        if (should_execute()) {
            set_int_var($1, $3);
            printf("Assigned: %s = %d\n", $1, $3);
        }
    }
    | IDENTIFIER ASSIGN bool_expr {
        if (should_execute()) {
            set_bool_var($1, $3);
            printf("Assigned: %s = %s\n", $1, $3 ? "true" : "false");
        }
    }
    ;

/* Fixed: Universal expression that properly detects variable types */
any_expr
    : IDENTIFIER {
        Variable* v = find_var($1);
        if (v) {
            $$.type = v->type;
            if (v->type == 0) {
                $$.ival = v->ival;
                $$.sval = NULL;
                $$.bval = 0;
            } else if (v->type == 1) {
                $$.sval = v->sval ? strdup(v->sval) : strdup("");
                $$.ival = 0;
                $$.bval = 0;
            } else {
                $$.bval = v->bval;
                $$.ival = 0;
                $$.sval = NULL;
            }
        } else {
            fprintf(stderr, "Error [Line %d]: Undefined variable '%s'\n", line_num, $1);
            $$.type = 1;
            $$.sval = strdup("");
            $$.ival = 0;
            $$.bval = 0;
        }
    }
    | STRING_LITERAL {
        $$.type = 1;
        $$.sval = $1;
        $$.ival = 0;
        $$.bval = 0;
    }
    | INT_LITERAL {
        $$.type = 0;
        $$.ival = $1;
        $$.sval = NULL;
        $$.bval = 0;
    }
    | BOOL_LITERAL {
        $$.type = 2;
        $$.bval = $1;
        $$.ival = 0;
        $$.sval = NULL;
    }
    | CONCAT LPAREN string_expr COMMA string_expr RPAREN { 
        $$.type = 1;
        $$.sval = str_concat($3, $5);;
        $$.ival = 0;
        $$.bval = 0;
        printf("  concat(\"%s\", \"%s\") = \"%s\"\n", $3, $5, $$.sval);
    }
    | SUBSTRING LPAREN string_expr COMMA int_expr COMMA int_expr RPAREN {
        $$.type = 1;
        if ($5 < 0) {
            fprintf(stderr, "Error: Start position cannot be negative\n");
            $$.sval = strdup("");
        } else if ($7 < 0) {
            fprintf(stderr, "Error: Length cannot be negative\n");
            $$.sval = strdup("");
        } else {
            $$.sval = str_substring($3, $5, $7);
            printf("  substring(\"%s\", %d, %d) = \"%s\"\n", $3, $5, $7, $$.sval);
        }
        $$.ival = 0;
        $$.bval = 0;
    }
    | REVERSE LPAREN string_expr RPAREN {
        $$.type = 1;
        $$.sval = str_reverse($3);
        $$.ival = 0;
        $$.bval = 0;
        printf("  reverse(\"%s\") = \"%s\"\n", $3, $$.sval);
    }
    | REPLACE LPAREN string_expr COMMA string_expr COMMA string_expr RPAREN {
        $$.type = 1;
        $$.sval = str_replace($3, $5, $7);
        $$.ival = 0;
        $$.bval = 0;
        printf("  replace(\"%s\", \"%s\", \"%s\") = \"%s\"\n", $3, $5, $7, $$.sval);
    }
    | ROTATE LPAREN string_expr COMMA int_expr RPAREN {
        $$.type = 1;
        $$.sval = str_rotate($3, $5);
        $$.ival = 0;
        $$.bval = 0;
        printf("  rotate(\"%s\", %d) = \"%s\"\n", $3, $5, $$.sval);
    }
    | SHUFFLE LPAREN string_expr RPAREN {
        $$.type = 1;
        $$.sval = str_shuffle($3);
        $$.ival = 0;
        $$.bval = 0;
        printf("  shuffle(\"%s\") = \"%s\"\n", $3, $$.sval);
    }
    | TO_UPPER LPAREN string_expr RPAREN {
        $$.type = 1;
        $$.sval = str_toUpper($3);
        $$.ival = 0;
        $$.bval = 0;
        printf("  toUpper(\"%s\") = \"%s\"\n", $3, $$.sval);
    }
    | TO_LOWER LPAREN string_expr RPAREN {
        $$.type = 1;
        $$.sval = str_toLower($3);
        $$.ival = 0;
        $$.bval = 0;
        printf("  toLower(\"%s\") = \"%s\"\n", $3, $$.sval);
    }
    | CAPITALIZE LPAREN string_expr RPAREN {
        $$.type = 1;
        $$.sval = str_capitalize($3);
        $$.ival = 0;
        $$.bval = 0;
        printf("  capitalize(\"%s\") = \"%s\"\n", $3, $$.sval);
    }
    | TO_UPPER_FIRST LPAREN string_expr RPAREN {
        $$.type = 1;
        $$.sval = str_toUpperFirst($3);
        $$.ival = 0;
        $$.bval = 0;
        printf("  toUpperFirst(\"%s\") = \"%s\"\n", $3, $$.sval);
    }
    | SWAP_CASE LPAREN string_expr RPAREN {
        $$.type = 1;
        $$.sval = str_swapCase($3);
        $$.ival = 0;
        $$.bval = 0;
        printf("  swapCase(\"%s\") = \"%s\"\n", $3, $$.sval);
    }
    | LENGTH LPAREN string_expr RPAREN {
        $$.type = 0;
        $$.ival = str_length_no_whitespace($3);
        $$.sval = NULL;
        $$.bval = 0;
        printf("  length(\"%s\") = %d (non-whitespace characters)\n", $3, $$.ival);
    }
    | INDEXOF LPAREN string_expr COMMA string_expr RPAREN {
        $$.type = 0;
        $$.ival = str_indexOf($3, $5);
        $$.sval = NULL;
        $$.bval = 0;
        printf("  indexOf(\"%s\", \"%s\") = %d\n", $3, $5, $$.ival);
    }
    | CHARAT LPAREN string_expr COMMA int_expr RPAREN {
        char c = str_charAt($3, $5);
        $$.type = 1;
        char* result = (char*)malloc(2);
        result[0] = c;
        result[1] = '\0';
        $$.sval = result;
        $$.ival = 0;
        $$.bval = 0;
        printf("  charAt(\"%s\", %d) = '%c'\n", $3, $5, c);
    }
    | COUNT_VOWELS LPAREN string_expr RPAREN {
        $$.type = 0;
        $$.ival = str_count_vowels($3);
        $$.sval = NULL;
        $$.bval = 0;
        printf("  countVowels(\"%s\") = %d\n", $3, $$.ival);
    }
    | COUNT_CONSONANTS LPAREN string_expr RPAREN {
        $$.type = 0;
        $$.ival = str_count_consonants($3);
        $$.sval = NULL;
        $$.bval = 0;
        printf("  countConsonants(\"%s\") = %d\n", $3, $$.ival);
    }
    | PALINDROME LPAREN string_expr RPAREN {
        $$.type = 2;
        $$.bval = str_palindrome($3);
        $$.ival = 0;
        $$.sval = NULL;
        str_palindrome_check($3);
    }
    | any_expr PLUS any_expr {
        $$.type = 0;
        $$.ival = $1.ival + $3.ival;
        $$.sval = NULL;
        $$.bval = 0;
    }
    | any_expr MINUS any_expr {
        $$.type = 0;
        $$.ival = $1.ival - $3.ival;
        $$.sval = NULL;
        $$.bval = 0;
    }
    | any_expr MULTIPLY any_expr {
        $$.type = 0;
        $$.ival = $1.ival * $3.ival;
        $$.sval = NULL;
        $$.bval = 0;
    }
    | any_expr DIVIDE any_expr {
        $$.type = 0;
        if ($3.ival == 0) {
            yyerror("Division by zero");
            $$.ival = 0;
        } else {
            $$.ival = $1.ival / $3.ival;
        }
        $$.sval = NULL;
        $$.bval = 0;
    }
    | any_expr MODULO any_expr {
        $$.type = 0;
        if ($3.ival == 0) {
            yyerror("Modulo by zero");
            $$.ival = 0;
        } else {
            $$.ival = $1.ival % $3.ival;
        }
        $$.sval = NULL;
        $$.bval = 0;
    }
    | any_expr EQ any_expr {
        $$.type = 2;
        if ($1.type == 1 && $3.type == 1) {
            $$.bval = (strcmp($1.sval ? $1.sval : "", $3.sval ? $3.sval : "") == 0);
        } else {
            $$.bval = ($1.ival == $3.ival);
        }
        $$.ival = 0;
        $$.sval = NULL;
    }
    | any_expr NEQ any_expr {
        $$.type = 2;
        if ($1.type == 1 && $3.type == 1) {
            $$.bval = (strcmp($1.sval ? $1.sval : "", $3.sval ? $3.sval : "") != 0);
        } else {
            $$.bval = ($1.ival != $3.ival);
        }
        $$.ival = 0;
        $$.sval = NULL;
    }
    | any_expr LT any_expr {
        $$.type = 2;
        $$.bval = ($1.ival < $3.ival);
        $$.ival = 0;
        $$.sval = NULL;
    }
    | any_expr GT any_expr {
        $$.type = 2;
        $$.bval = ($1.ival > $3.ival);
        $$.ival = 0;
        $$.sval = NULL;
    }
    | any_expr LE any_expr {
        $$.type = 2;
        $$.bval = ($1.ival <= $3.ival);
        $$.ival = 0;
        $$.sval = NULL;
    }
    | any_expr GE any_expr {
        $$.type = 2;
        $$.bval = ($1.ival >= $3.ival);
        $$.ival = 0;
        $$.sval = NULL;
    }
    | any_expr AND any_expr {
        $$.type = 2;
        $$.bval = ($1.bval && $3.bval);
        $$.ival = 0;
        $$.sval = NULL;
    }
    | any_expr OR any_expr {
        $$.type = 2;
        $$.bval = ($1.bval || $3.bval);
        $$.ival = 0;
        $$.sval = NULL;
    }
    | NOT any_expr {
        $$.type = 2;
        $$.bval = !$2.bval;
        $$.ival = 0;
        $$.sval = NULL;
    }
    | MINUS any_expr %prec UMINUS {
        $$.type = 0;
        $$.ival = -$2.ival;
        $$.sval = NULL;
        $$.bval = 0;
    }
    | LPAREN any_expr RPAREN {
        $$ = $2;
    }
    ;

print_stmt
    : PRINT LPAREN any_expr RPAREN {
        if (should_execute()) {
            if ($3.type == 1) {
                printf("OUTPUT: %s", $3.sval ? $3.sval : "");
            } else if ($3.type == 0) {
                printf("OUTPUT: %d", $3.ival);
            } else {
                printf("OUTPUT: %s", $3.bval ? "true" : "false");
            }
        }
    }
    | PRINTLN LPAREN any_expr RPAREN {
        if (should_execute()) {
            if ($3.type == 1) {
                printf("OUTPUT: %s\n", $3.sval ? $3.sval : "");
            } else if ($3.type == 0) {
                printf("OUTPUT: %d\n", $3.ival);
            } else {
                printf("OUTPUT: %s\n", $3.bval ? "true" : "false");
            }
        }
    }
    ;

if_stmt
    : IF LPAREN any_expr RPAREN if_then_marker LBRACE statement_list RBRACE {
        pop_exec();
        if (should_execute()) {
            printf("IF condition: %s\n", $3.bval ? "TRUE - executed" : "FALSE - skipped");
        }
    }
    | IF LPAREN any_expr RPAREN if_then_marker LBRACE statement_list RBRACE 
      ELSE else_marker LBRACE statement_list RBRACE {
        pop_exec();
        if (should_execute()) {
            printf("IF-ELSE condition: %s\n", $3.bval ? "TRUE - if block" : "FALSE - else block");
        }
    }
    ;

if_then_marker
    : /* empty */ { push_exec($<expr>-1.bval); }
    ;

else_marker
    : /* empty */ { 
        int last_cond = cond_stack[exec_depth - 1]; 
        pop_exec(); 
        push_exec(!last_cond); 
    }
    ;

while_stmt
    : WHILE LPAREN any_expr RPAREN LBRACE statement_list RBRACE {
        printf("WHILE loop (condition: %s)\n", $3.bval ? "true" : "false");
    }
    ;

/* String Expressions - used for declarations and assignments */
string_expr
    : STRING_LITERAL { $$ = $1; }
    | IDENTIFIER {
        Variable* v = find_var($1);
        if (v && v->type == 1) {
            $$ = v->sval ? strdup(v->sval) : strdup("");
        } else {
            $$ = strdup("");
        }
    }
    | CONCAT LPAREN string_expr COMMA string_expr RPAREN {
        $$ = str_concat($3, $5);
        printf("  concat(\"%s\", \"%s\") = \"%s\"\n", $3, $5, $$);
    }
    | SUBSTRING LPAREN string_expr COMMA int_expr COMMA int_expr RPAREN {
        if ($5 < 0) {
            fprintf(stderr, "Error: Start position cannot be negative\n");
            $$ = strdup("");
        } else if ($7 < 0) {
            fprintf(stderr, "Error: Length cannot be negative\n");
            $$ = strdup("");
        } else {
            $$ = str_substring($3, $5, $7);
            if ($$) {
                printf("  substring(\"%s\", %d, %d) = \"%s\"\n", $3, $5, $7, $$);
            }
        }
    }
    | REVERSE LPAREN string_expr RPAREN {
        $$ = str_reverse($3);
        printf("  reverse(\"%s\") = \"%s\"\n", $3, $$);
    }
    | REPLACE LPAREN string_expr COMMA string_expr COMMA string_expr RPAREN {
        $$ = str_replace($3, $5, $7);
        if ($$) {
            printf("  replace(\"%s\", \"%s\", \"%s\") = \"%s\"\n", $3, $5, $7, $$);
        }
    }
    | case_expr { $$ = $1; }
    | pattern_expr { $$ = $1; }
    ;

pattern_expr
    : ROTATE LPAREN string_expr COMMA int_expr RPAREN {
        $$ = str_rotate($3, $5);
        printf("  rotate(\"%s\", %d) = \"%s\"\n", $3, $5, $$);
    }
    | SHUFFLE LPAREN string_expr RPAREN {
        $$ = str_shuffle($3);
        printf("  shuffle(\"%s\") = \"%s\"\n", $3, $$);
    }
    ;

case_expr
    : TO_UPPER LPAREN string_expr RPAREN {
        $$ = str_toUpper($3);
        printf("  toUpper(\"%s\") = \"%s\"\n", $3, $$);
    }
    | TO_LOWER LPAREN string_expr RPAREN {
        $$ = str_toLower($3);
        printf("  toLower(\"%s\") = \"%s\"\n", $3, $$);
    }
    | CAPITALIZE LPAREN string_expr RPAREN {
        $$ = str_capitalize($3);
        printf("  capitalize(\"%s\") = \"%s\"\n", $3, $$);
    }
    | TO_UPPER_FIRST LPAREN string_expr RPAREN {
        $$ = str_toUpperFirst($3);
        printf("  toUpperFirst(\"%s\") = \"%s\"\n", $3, $$);
    }
    | SWAP_CASE LPAREN string_expr RPAREN {
        $$ = str_swapCase($3);
        printf("  swapCase(\"%s\") = \"%s\"\n", $3, $$);
    }
    ;

int_expr
    : INT_LITERAL { $$ = $1; }
    | IDENTIFIER {
        Variable* v = find_var($1);
        if (v && v->type == 0) {
            $$ = v->ival;
        } else {
            $$ = 0;
        }
    }
    | LENGTH LPAREN string_expr RPAREN {
        $$ = str_length_no_whitespace($3);
        printf("  length(\"%s\") = %d (non-whitespace characters)\n", $3, $$);
    }
    | INDEXOF LPAREN string_expr COMMA string_expr RPAREN {
        $$ = str_indexOf($3, $5);
        printf("  indexOf(\"%s\", \"%s\") = %d\n", $3, $5, $$);
    }
    | CHARAT LPAREN string_expr COMMA int_expr RPAREN {
        char c = str_charAt($3, $5);
        $$ = (int)c;
        printf("  charAt(\"%s\", %d) = '%c' (ASCII: %d)\n", $3, $5, c, $$);
    }
    | COUNT_VOWELS LPAREN string_expr RPAREN {
        $$ = str_count_vowels($3);
        printf("  countVowels(\"%s\") = %d\n", $3, $$);
    }
    | COUNT_CONSONANTS LPAREN string_expr RPAREN {
        $$ = str_count_consonants($3);
        printf("  countConsonants(\"%s\") = %d\n", $3, $$);
    }
    | int_expr PLUS int_expr { $$ = $1 + $3; }
    | int_expr MINUS int_expr { $$ = $1 - $3; }
    | int_expr MULTIPLY int_expr { $$ = $1 * $3; }
    | int_expr DIVIDE int_expr {
        if ($3 == 0) {
            yyerror("Division by zero");
            $$ = 0;
        } else {
            $$ = $1 / $3;
        }
    }
    | int_expr MODULO int_expr {
        if ($3 == 0) {
            yyerror("Modulo by zero");
            $$ = 0;
        } else {
            $$ = $1 % $3;
        }
    }
    | MINUS int_expr %prec UMINUS { $$ = -$2; }
    | LPAREN int_expr RPAREN { $$ = $2; }
    ;

bool_expr
    : BOOL_LITERAL { $$ = $1; }
    | IDENTIFIER {
        Variable* v = find_var($1);
        if (v && v->type == 2) {
            $$ = v->bval;
        } else {
            $$ = 0;
        }
    }
    | PALINDROME LPAREN string_expr RPAREN {
        $$ = str_palindrome($3);
        str_palindrome_check($3);
    }
    | int_expr EQ int_expr { $$ = ($1 == $3); }
    | int_expr NEQ int_expr { $$ = ($1 != $3); }
    | int_expr LT int_expr { $$ = ($1 < $3); }
    | int_expr GT int_expr { $$ = ($1 > $3); }
    | int_expr LE int_expr { $$ = ($1 <= $3); }
    | int_expr GE int_expr { $$ = ($1 >= $3); }
    | string_expr EQ string_expr { $$ = (strcmp($1, $3) == 0); }
    | string_expr NEQ string_expr { $$ = (strcmp($1, $3) != 0); }
    | bool_expr AND bool_expr { $$ = ($1 && $3); }
    | bool_expr OR bool_expr { $$ = ($1 || $3); }
    | NOT bool_expr { $$ = !$2; }
    | LPAREN bool_expr RPAREN { $$ = $2; }
    ;

%%

/* Error Handler */
void yyerror(const char* s) {
    error_count++;
    fprintf(stderr, "Error: %s at Line %d, Col %d\n", s, line_num, col_num);
}

/* ============================================= */
/* SYMBOL TABLE FUNCTIONS                       */
/* ============================================= */

Variable* find_var(const char* name) {
    for (int i = 0; i < var_count; i++) {
        if (strcmp(vars[i].name, name) == 0) {
            return &vars[i];
        }
    }
    return NULL;
}

Variable* add_var(const char* name, int type) {
    Variable* existing = find_var(name);
    if (existing) {
        fprintf(stderr, "Warning [Line %d]: Variable '%s' already declared\n", 
                line_num, name);
        return existing;
    }
    
    if (var_count >= MAX_VARS) {
        fprintf(stderr, "Error: Too many variables (max %d)\n", MAX_VARS);
        exit(1);
    }
    
    Variable* v = &vars[var_count++];
    strncpy(v->name, name, 64);
    v->name[64] = '\0';
    v->type = type;
    v->ival = 0;
    v->sval = strdup("");
    v->bval = 0;
    return v;
}

void set_int_var(const char* name, int val) {
    Variable* v = find_var(name);
    if (v) {
        v->ival = val;
        v->type = 0;
    } else {
        fprintf(stderr, "Error [Line %d]: Undefined variable '%s'\n", line_num, name);
    }
}

void set_string_var(const char* name, const char* val) {
    Variable* v = find_var(name);
    if (v) {
        if (v->sval) free(v->sval);
        v->sval = strdup(val);
        v->type = 1;
    } else {
        fprintf(stderr, "Error [Line %d]: Undefined variable '%s'\n", line_num, name);
    }
}

void set_bool_var(const char* name, int val) {
    Variable* v = find_var(name);
    if (v) {
        v->bval = val;
        v->type = 2;
    } else {
        fprintf(stderr, "Error [Line %d]: Undefined variable '%s'\n", line_num, name);
    }
}

int get_int_var(const char* name) {
    Variable* v = find_var(name);
    if (v) return v->ival;
    fprintf(stderr, "Error [Line %d]: Undefined variable '%s'\n", line_num, name);
    return 0;
}

char* get_string_var(const char* name) {
    Variable* v = find_var(name);
    if (v) return v->sval;
    fprintf(stderr, "Error [Line %d]: Undefined variable '%s'\n", line_num, name);
    return strdup("");
}

int get_bool_var(const char* name) {
    Variable* v = find_var(name);
    if (v) return v->bval;
    fprintf(stderr, "Error [Line %d]: Undefined variable '%s'\n", line_num, name);
    return 0;
}

int get_var_type(const char* name) {
    Variable* v = find_var(name);
    if (v) return v->type;
    return -1;
}

/* ============================================= */
/* STRING OPERATION FUNCTIONS                   */
/* ============================================= */

char* str_concat(const char* s1, const char* s2) {
    if (!s1) s1 = "";
    if (!s2) s2 = "";
    char* result = (char*)malloc(strlen(s1) + strlen(s2) + 1);
    if (!result) {
        fprintf(stderr, "Error: Memory allocation failed in concat\n");
        exit(1);
    }
    strcpy(result, s1);
    strcat(result, s2);
    return result;
}

int str_length_no_whitespace(const char* s) {
    if (!s) return 0;
    int count = 0;
    while (*s) {
        if (*s != ' ' && *s != '\t' && *s != '\n') {
            count++;
        }
        s++;
    }
    return count;
}

int str_length(const char* s) {
    if (!s) return 0;
    return strlen(s);
}

char* str_substring(const char* s, int start, int len) {
    if (s == NULL) return NULL;
    int L = strlen(s);
    
    if (start < 0) start = 0;
    if (start >= L) return strdup("");
    if (len < 0) len = 0;
    if (start + len > L) len = L - start;
    
    char* result = (char*)malloc(len + 1);
    if (!result) {
        fprintf(stderr, "Error: Memory allocation failed in substring\n");
        exit(1);
    }
    
    memcpy(result, s + start, len);
    result[len] = '\0';
    return result;
}

char* str_reverse(const char* s) {
    if (!s) return strdup("");
    int len = strlen(s);
    char* result = (char*)malloc(len + 1);
    if (!result) {
        fprintf(stderr, "Error: Memory allocation failed in reverse\n");
        exit(1);
    }
    for (int i = 0; i < len; i++) {
        result[i] = s[len - 1 - i];
    }
    result[len] = '\0';
    return result;
}

int str_palindrome(const char* s) {
    if (!s || strlen(s) == 0) return 1;
    int len = strlen(s);
    int is_palindrome = 1;
    
    for (int i = 0; i < len / 2; i++) {
        char left = tolower((unsigned char)s[i]);
        char right = tolower((unsigned char)s[len - 1 - i]);
        if (left != right) {
            is_palindrome = 0;
            break;
        }
    }
    return is_palindrome;
}

void str_palindrome_check(const char* s) {
    if (!s) {
        printf("  palindrome(NULL) = true (empty string)\n");
        return;
    }
    
    int result = str_palindrome(s);
    
    if (result) {
        printf("  palindrome(\"%s\") = true - The string IS a palindrome\n", s);
    } else {
        printf("  palindrome(\"%s\") = false - The string is NOT a palindrome\n", s);
    }
}

char str_charAt(const char* s, int index) {
    if (!s) {
        fprintf(stderr, "Error: NULL string in charAt\n");
        return '\0';
    }
    int len = strlen(s);
    if (index < 0 || index >= len) {
        fprintf(stderr, "Error: charAt index %d out of bounds (length: %d)\n", 
                index, len);
        return '\0';
    }
    return s[index];
}

int str_indexOf(const char* s, const char* sub) {
    if (!s || !sub) return -1;
    char* pos = strstr(s, sub);
    if (pos) {
        return pos - s;
    }
    return -1;
}

char* str_replace(const char* s, const char* old, const char* newstr) {
    if (!s) return strdup("");
    if (!old || strlen(old) == 0) return strdup(s);
    if (!newstr) newstr = "";

    int count = 0;
    const char* tmp = s;
    while ((tmp = strstr(tmp, old))) {
        count++;
        tmp += strlen(old);
    }

    if (count == 0) return strdup(s);

    size_t old_len = strlen(old);
    size_t new_len = strlen(newstr);
    size_t result_len = strlen(s) + count * (new_len - old_len) + 1;

    char* result = (char*)malloc(result_len);
    if (!result) {
        fprintf(stderr, "Error: Memory allocation failed in replace\n");
        exit(1);
    }
    result[0] = '\0';

    const char* p = s;
    const char* pos;

    while ((pos = strstr(p, old))) {
        strncat(result, p, pos - p);
        strcat(result, newstr);
        p = pos + old_len;
    }

    strcat(result, p);

    return result;
}

char* str_rotate(const char* str, int n) {
    if (!str) return strdup("");
    
    int len = strlen(str);
    
    if (len <= 1 || n == 0) {
        return strdup(str);
    }
    
    n = n % len;
    
    if (n < 0) {
        n += len;
    }
    
    char* rotated = (char*)malloc(len + 1);
    if (!rotated) {
        fprintf(stderr, "Error: Memory allocation failed in rotate\n");
        exit(1);
    }
    
    strncpy(rotated, str + len - n, n);
    strncpy(rotated + n, str, len - n);
    
    rotated[len] = '\0';
    
    return rotated;
}

char* str_shuffle(const char* str) {
    if (!str) return strdup("");
    
    int len = strlen(str);
    
    if (len <= 1) {
        return strdup(str);
    }
    
    char* shuffled = strdup(str);
    if (!shuffled) {
        fprintf(stderr, "Error: Memory allocation failed in shuffle\n");
        exit(1);
    }
    
    if (!random_initialized) {
        srand(time(NULL));
        random_initialized = 1;
    }
    
    for (int i = len - 1; i > 0; i--) {
        int j = rand() % (i + 1);
        
        char temp = shuffled[i];
        shuffled[i] = shuffled[j];
        shuffled[j] = temp;
    }
    
    return shuffled;
}

int is_vowel(char c) {
    c = tolower((unsigned char)c);
    return (c == 'a' || c == 'e' || c == 'i' || c == 'o' || c == 'u');
}

int is_consonant(char c) {
    c = tolower((unsigned char)c);
    return (isalpha(c) && !is_vowel(c));
}

int str_count_vowels(const char* s) {
    if (!s) return 0;
    
    int vowel_count = 0;
    while (*s) {
        if (is_vowel(*s)) {
            vowel_count++;
        }
        s++;
    }
    return vowel_count;
}

int str_count_consonants(const char* s) {
    if (!s) return 0;
    
    int consonant_count = 0;
    while (*s) {
        if (is_consonant(*s)) {
            consonant_count++;
        }
        s++;
    }
    return consonant_count;
}

void str_count_vc(const char* s) {
    if (!s) {
        printf("  countVC(NULL): Vowels: 0, Consonants: 0\n");
        return;
    }
    
    int vowel_count = 0;
    int consonant_count = 0;
    
    const char* ptr = s;
    while (*ptr) {
        if (is_vowel(*ptr)) {
            vowel_count++;
        } else if (is_consonant(*ptr)) {
            consonant_count++;
        }
        ptr++;
    }
    
    printf("  countVC(\"%s\"):\n", s);
    printf("    Vowels: %d\n", vowel_count);
    printf("    Consonants: %d\n", consonant_count);
    printf("    Total letters: %d\n", vowel_count + consonant_count);
}

char* str_toUpper(const char* s) {
    if (!s) {
        fprintf(stderr, "Error: NULL string in toUpper\n");
        return strdup("");
    }
    int len = strlen(s);
    char* result = (char*)malloc(len + 1);
    if (!result) {
        fprintf(stderr, "Error: Memory allocation failed in toUpper\n");
        exit(1);
    }
    for (int i = 0; i < len; i++) {
        result[i] = toupper((unsigned char)s[i]);
    }
    result[len] = '\0';
    return result;
}

char* str_toLower(const char* s) {
    if (!s) {
        fprintf(stderr, "Error: NULL string in toLower\n");
        return strdup("");
    }
    int len = strlen(s);
    char* result = (char*)malloc(len + 1);
    if (!result) {
        fprintf(stderr, "Error: Memory allocation failed in toLower\n");
        exit(1);
    }
    for (int i = 0; i < len; i++) {
        result[i] = tolower((unsigned char)s[i]);
    }
    result[len] = '\0';
    return result;
}

char* str_capitalize(const char* s) {
    if (!s) {
        fprintf(stderr, "Error: NULL string in capitalize\n");
        return strdup("");
    }
    int len = strlen(s);
    char* result = (char*)malloc(len + 1);
    if (!result) {
        fprintf(stderr, "Error: Memory allocation failed in capitalize\n");
        exit(1);
    }
    int cap_next = 1;
    for (int i = 0; i < len; i++) {
        if (isspace((unsigned char)s[i])) {
            result[i] = s[i];
            cap_next = 1;
        } else if (cap_next) {
            result[i] = toupper((unsigned char)s[i]);
            cap_next = 0;
        } else {
            result[i] = tolower((unsigned char)s[i]);
        }
    }
    result[len] = '\0';
    return result;
}

char* str_toUpperFirst(const char* s) {
    if (!s) {
        fprintf(stderr, "Error: NULL string in toUpperFirst\n");
        return strdup("");
    }
    int len = strlen(s);
    if (len == 0) return strdup("");
    
    char* result = (char*)malloc(len + 1);
    if (!result) {
        fprintf(stderr, "Error: Memory allocation failed in toUpperFirst\n");
        exit(1);
    }
    result[0] = toupper((unsigned char)s[0]);
    for (int i = 1; i < len; i++) {
        result[i] = tolower((unsigned char)s[i]);
    }
    result[len] = '\0';
    return result;
}

char* str_swapCase(const char* s) {
    if (!s) {
        fprintf(stderr, "Error: NULL string in swapCase\n");
        return strdup("");
    }
    int len = strlen(s);
    char* result = (char*)malloc(len + 1);
    if (!result) {
        fprintf(stderr, "Error: Memory allocation failed in swapCase\n");
        exit(1);
    }
    for (int i = 0; i < len; i++) {
        if (isupper((unsigned char)s[i])) {
            result[i] = tolower((unsigned char)s[i]);
        } else if (islower((unsigned char)s[i])) {
            result[i] = toupper((unsigned char)s[i]);
        } else {
            result[i] = s[i];
        }
    }
    result[len] = '\0';
    return result;
}

/* ============================================= */
/* HELP SYSTEM FUNCTIONS                        */
/* ============================================= */

void print_quick_help() {
    printf("\n");
    printf("  Quick Commands:\n");
    printf("    help;     - Show detailed help and examples\n");
    printf("    exit;     - Exit the program\n");
    printf("\n");
}

void print_help_menu() {
    printf("\n");
    printf("================================================================================\n");
    printf("                              HELP MENU                                         \n");
    printf("================================================================================\n");
    printf("\n");
    printf("  BASIC RULES:\n");
    printf("  ------------\n");
    printf("    1. End every statement with semicolon (;)\n");
    printf("    2. Strings use double quotes: \"hello\"\n");
    printf("    3. Declare variables before use\n");
    printf("    4. Use println() to display output\n");
    printf("\n");
    printf("  VARIABLE TYPES:\n");
    printf("  ----------------\n");
    printf("    string name = \"John\";      String variable\n");
    printf("    int age = 25;               Integer variable\n");
    printf("    bool flag = true;           Boolean (true/false)\n");
    printf("\n");
    printf("  STRING OPERATIONS:\n");
    printf("  -------------------\n");
    printf("    concat(s1, s2)              Join strings\n");
    printf("    substring(s, start, len)    Extract part of string\n");
    printf("    length(s)                   Get string length\n");
    printf("    reverse(s)                  Reverse string\n");
    printf("    replace(s, old, new)        Replace text\n");
    printf("    charAt(s, index)            Get character at position\n");
    printf("    indexOf(s, sub)             Find substring position\n");
    printf("\n");
    printf("  PATTERN MANIPULATION:\n");
    printf("  ----------------------\n");
    printf("    rotate(s, n)                Rotate string by n positions\n");
    printf("    shuffle(s)                  Randomly shuffle characters\n");
    printf("\n");
    printf("  STRING ANALYSIS:\n");
    printf("  -----------------\n");
    printf("    palindrome(s)               Check if palindrome (returns bool)\n");
    printf("    countVowels(s)              Count vowels\n");
    printf("    countConsonants(s)          Count consonants\n");
    printf("    countVC(s);                 Show vowel and consonant count\n");
    printf("\n");
    printf("  CASE CONVERSION:\n");
    printf("  -----------------\n");
    printf("    toUpper(s)                  Convert to UPPERCASE\n");
    printf("    toLower(s)                  Convert to lowercase\n");
    printf("    capitalize(s)               Capitalize Each Word\n");
    printf("    toUpperFirst(s)             Capitalize first letter only\n");
    printf("    swapCase(s)                 Swap case of each character\n");
    printf("\n");

    printf("  CONTROL FLOW:\n");
    printf("  --------------\n");
    printf("    if (condition) { ... }\n");
    printf("    if (condition) { ... } else { ... }\n");
    printf("    while (condition) { ... }\n");
    printf("\n");
    printf("================================================================================\n");
    printf("                              EXAMPLES                                          \n");
    printf("================================================================================\n");
    printf("\n");
    printf("  Example 1: Basic String\n");
    printf("  -------------------------\n");
    printf("    string name = \"John\";\n");
    printf("    println(name);\n");
    printf("    println(toUpper(name));\n");
    printf("\n");
    printf("  Example 2: String Operations\n");
    printf("  ------------------------------\n");
    printf("    string greeting = concat(\"Hello\", \" World\");\n");
    printf("    println(greeting);\n");
    printf("    println(reverse(greeting));\n");
    printf("    println(substring(greeting, 0, 5));\n");
    printf("\n");
    printf("  Example 3: Palindrome Check\n");
    printf("  -----------------------------\n");
    printf("    bool check = palindrome(\"racecar\");\n");
    printf("    println(check);\n");
    printf("\n");
    printf("  Example 4: Counting\n");
    printf("  ---------------------\n");
    printf("    int v = countVowels(\"Hello\");\n");
    printf("    int c = countConsonants(\"Hello\");\n");
    printf("    println(v);\n");
    printf("    println(c);\n");
    printf("    countVC(\"Hello World\");\n");
    printf("\n");
    printf("  Example 5: Chained Operations\n");
    printf("  -------------------------------\n");
    printf("    println(toUpper(concat(\"hello\", \" world\")));\n");
    printf("    println(capitalize(toLower(\"HELLO WORLD\")));\n");
    printf("\n");
    printf("  Example 6: Conditional\n");
    printf("  ------------------------\n");
    printf("    bool isPalin = palindrome(\"madam\");\n");
    printf("    if (isPalin) {\n");
    printf("        println(\"It is a palindrome!\");\n");
    printf("    } else {\n");
    printf("        println(\"Not a palindrome.\");\n");
    printf("    }\n");
    printf("\n");
    printf("================================================================================\n");
    printf("                                TIPS                                            \n");
    printf("================================================================================\n");
    printf("\n");
    printf("    * End every statement with semicolon (;)\n");
    printf("    * Strings must be in double quotes: \"like this\"\n");
    printf("    * String index starts from 0, not 1\n");
    printf("    * Use // for comments\n");
    printf("    * Press Ctrl+D (Linux/Mac) or Ctrl+Z (Windows) to exit\n");
    printf("\n");
    printf("================================================================================\n");
    printf("\n");
}


void print_welcome() {
    printf("\n");
    printf("================================================================================\n");
    printf("                    MINI STRING COMPILER v1.0                                   \n");
    printf("================================================================================\n");
    printf("\n");
    printf("  A simple compiler for string operations.\n");
    printf("\n");
    printf("  Commands:\n");
    printf("    help;                       Show detailed help and examples\n");
    printf("    exit;                       Exit the program\n");
    printf("\n");
    printf("  Quick Start:\n");
    printf("    string s = \"Hello World\";   Declare a string\n");
    printf("    println(s);                  Print the string\n");
    printf("    println(toUpper(s));         Print in uppercase\n");
    printf("\n");
    printf("  Available Operations:\n");
    printf("    String:   concat, substring, length, reverse, replace, charAt, indexOf\n");
    printf("    Pattern:  rotate, shuffle\n");
    printf("    Analysis: palindrome, countVowels, countConsonants, countVC\n");
    printf("    Case:     toUpper, toLower, capitalize, toUpperFirst, swapCase\n");
    printf("\n");
    printf("  Type 'help;' for detailed usage and examples.\n");
    printf("\n");
    printf("================================================================================\n");
    printf("\n");
}

/* ============================================= */
/* MAIN FUNCTION                                */
/* ============================================= */

int main(int argc, char* argv[]) {
    
    if (argc > 1) {
        /* File mode */
        yyin = fopen(argv[1], "r");
        if (!yyin) {
            fprintf(stderr, "Error: Cannot open file '%s'\n", argv[1]);
            return 1;
        }
        printf("\n");
        printf("================================================================================\n");
        printf("                    MINI STRING COMPILER v1.0                                   \n");
        printf("================================================================================\n");
        printf("  Reading from file: %s\n", argv[1]);
        printf("================================================================================\n");
        printf("\n");
        
    } else {
        /* Interactive mode */
        print_welcome();
        printf("Enter your code (end each statement with ;):\n\n");
        yyin = stdin;
    }
    
    yyparse();
    
    printf("\n");
    printf("================================================================================\n");
    if (error_count > 0) {
        printf("  Finished with %d error(s)\n", error_count);
    } else {
        printf("  Completed successfully - no errors\n");
    }
    printf("================================================================================\n");
    printf("\n");
    
    return (error_count > 0) ? 1 : 0;
}