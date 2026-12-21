module.exports = grammar({
  name: "nell",

  extras: $ => [/\s/, $.line_comment, $.block_comment],

  word: $ => $.identifier,

  conflicts: $ => [[$.return_statement], [$._top_level, $._statement], [$.type, $._expression], [$.binary_expression, $.unary_expression, $.postfix_expression]],

  rules: {
    source_file: $ => repeat($._top_level),

    _top_level: $ => choice(
      $.import_declaration,
      $.function_definition,
      $.struct_declaration,
      $.enum_declaration,
      $.extension_declaration,
      $.variable_declaration,
      $.named_block,
      $._statement,
    ),

    import_declaration: $ => seq("import", $.string, optional(seq("as", $.identifier))),

    function_definition: $ => seq(
      optional("mutating"), "func", field("name", choice($.identifier, $._operator)),
      "(", optional(seq($.parameter, repeat(seq(",", $.parameter)), optional(","))), ")",
      optional(seq("->", $.type)), $.block,
    ),
    parameter: $ => seq(field("name", $.identifier), ":", $.type, optional(seq("=", $._expression))),

    struct_declaration: $ => seq("struct", field("name", $.identifier), optional(seq(":", $.identifier)),
      "{", repeat(choice($.field_declaration, $.function_definition, $.variable_declaration)), "}"),
    field_declaration: $ => seq(field("name", $.identifier), ":", $.type, optional(seq("=", $._expression))),
    enum_declaration: $ => seq("enum", field("name", $.identifier), "{", optional(seq($.enum_variant, repeat(seq(";", $.enum_variant)), optional(";"))), "}"),
    enum_variant: $ => seq(field("name", $.identifier), optional(seq("=", $._expression))),
    extension_declaration: $ => seq("extension", $.identifier, "{", repeat(choice($.field_declaration, $.function_definition)), "}"),

    variable_declaration: $ => seq(choice("var", "let"), field("name", $.identifier),
      optional(seq(":", $.type)), optional(seq(choice("=", ":="), $._expression))),
    block: $ => seq("{", repeat($._statement), "}"),
    _statement: $ => choice($.variable_declaration, $.if_statement, $.while_statement,
      $.for_statement, $.switch_statement, $.return_statement, $.break_statement,
      $.continue_statement, $.block, $.named_block, $._expression),
    if_statement: $ => seq("if", $._expression, $.block, repeat(seq("else", "if", $._expression, $.block)), optional(seq("else", $.block))),
    while_statement: $ => seq("while", $._expression, $.block),
    for_statement: $ => seq("for", optional(seq($.identifier, ",")), $._expression, "..", $._expression, $.block),
    switch_statement: $ => seq("if", $._expression, "==", "{", repeat($.switch_case), "}"),
    switch_case: $ => seq("case", optional($._expression), $.block),
    return_statement: $ => seq("return", optional($._expression)),
    break_statement: $ => "break",
    continue_statement: $ => "continue",
    named_block: $ => seq($.named_block_name, "{", repeat($._statement), "}"),
    named_block_name: _ => token(seq("#", /[a-zA-Z_][a-zA-Z0-9_]*/)),

    type: $ => choice(
      prec.right(seq(optional(seq(field("namespace", $.identifier), ".")), field("name", $.identifier), repeat("*"), optional(seq("[", optional($._expression), "]")))),
      seq("(", commaSep($.type), ")", "->", $.type)),
    _expression: $ => choice($.binary_expression, $.unary_expression, $.call_expression,
      $.member_expression, $.index_expression, $.cast_expression, $.array_expression,
      $.parenthesized_expression, $.new_expression, $.sizeof_expression, $.alloc_expression,
      $.postfix_expression, $.identifier, $.number, $.string, $.boolean, $.null),
    binary_expression: $ => prec.left(1, seq($._expression, $._operator, $._expression)),
    unary_expression: $ => prec(2, seq(choice("!", "-", "+", "*", "&", "++", "--"), $._expression)),
    postfix_expression: $ => prec(4, seq($._expression, choice("++", "--"))),
    call_expression: $ => prec(3, seq(field("function", $._expression), "(", optional(commaSep1(choice($.named_argument, $._expression))), ")")),
    named_argument: $ => seq($.identifier, ":", $._expression),
    member_expression: $ => prec.left(3, seq($._expression, ".", field("member", $.identifier))),
    index_expression: $ => prec(3, seq($._expression, "[", $._expression, "]")),
    cast_expression: $ => seq("(", $.type, ")", $._expression),
    array_expression: $ => seq("[", optional(commaSep1($._expression)), "]"),
    parenthesized_expression: $ => seq("(", $._expression, ")"),
    new_expression: $ => seq("new", $.identifier, "(", optional(commaSep1($._expression)), ")"),
    sizeof_expression: $ => seq("sizeof", "(", $.type, ")"),
    alloc_expression: $ => seq("alloc", "(", $.type, optional(seq(",", $._expression)), ")"),

    _operator: _ => choice("+", "-", "*", "/", "%", "=", "+=", "-=", "*=", "/=", "%=", ">", ">=", "<", "<=", "==", "!=", "&&", "||", "++", "--", "!"),
    boolean: _ => choice("true", "false"),
    null: _ => "NULL",
    identifier: _ => /[a-zA-Z_][a-zA-Z0-9_]*/,
    number: _ => /0[xX][0-9a-fA-F]+|[0-9]+(\.[0-9]+)?([eE][+-]?[0-9]+)?/,
    string: _ => /"([^"\\]|\\.)*"/,
    line_comment: _ => token(seq("//", /.*/)),
    block_comment: _ => token(seq("/*", /([^*]|\*+[^*/])*\*+/, "/")),
  },
});

function commaSep(rule) { return optional(commaSep1(rule)); }
function commaSep1(rule) { return seq(rule, repeat(seq(",", rule)), optional(",")); }
