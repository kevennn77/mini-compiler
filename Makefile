CC = gcc
YACC = bison
LEX = flex
CFLAGS = -Wall

TARGET = compiler

all: $(TARGET)

$(TARGET): lex.yy.c y.tab.c
	$(CC) $(CFLAGS) -std=c99 -o $(TARGET) lex.yy.c y.tab.c

y.tab.c y.tab.h: parser.y
	$(YACC) -d -o y.tab.c parser.y

lex.yy.c: lexer.l y.tab.h
	$(LEX) -o lex.yy.c lexer.l

clean:
	rm -f $(TARGET) lex.yy.c y.tab.c y.tab.h 

run: $(TARGET)
	./$(TARGET)

test: $(TARGET)
	./$(TARGET) test.txt

.PHONY: all clean run test