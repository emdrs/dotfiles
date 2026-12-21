;; Nell keywords, as defined by transpiler/lexer.c
[
  "var" "let" "if" "else" "while" "for" "mutating" "func"
  "return" "struct" "enum" "extension"
  "import" "as" "case"
] @keyword
(break_statement) @keyword
(continue_statement) @keyword
(if_statement "if" @keyword)

["true" "false"] @boolean
(null) @constant.builtin
["new" "sizeof" "alloc"] @function.builtin

(identifier) @variable
((identifier) @variable.builtin (#eq? @variable.builtin "self"))
(function_definition name: (identifier) @function)
(parameter name: (identifier) @variable.parameter)
(struct_declaration name: (identifier) @type)
(enum_declaration name: (identifier) @type)
(new_expression (identifier) @type)
(enum_variant name: (identifier) @variable)
(field_declaration name: (identifier) @variable.member)
(variable_declaration name: (identifier) @variable)
(type name: (identifier) @type)
(named_block_name) @attribute
(call_expression function: (identifier) @function.call)
(member_expression member: (identifier) @variable.member)
(number) @number
(string) @string
(line_comment) @comment
(block_comment) @comment

[
  "+" "-" "*" "/" "%" "=" "+=" "-=" "*=" "/=" "%="
  ">" ">=" "<" "<=" "==" "!=" "&&" "||" "!" "++" "--" "->" ".."
] @operator

["(" ")" "[" "]" "{" "}"] @punctuation.bracket
["," ":" ";" "."] @punctuation.delimiter

":=" @punctuation.delimiter
