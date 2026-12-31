--[[

  ToneLang Grammar

  program           -> statement+ ;

  statement         -> styleStatement | exprStatement ;

  styleStatement    -> (simple_selector | ancestry_selector)+ "{" propDeclaration* "}" ;
  exprStatement     -> expression ";" ;

  propDeclaration   -> IDENTIFIER ":" (unary | list | IDENTIFIER) ";" ;

  expression        -> assignment ;

  assignment        -> "var" IDENTIFIER ":" (unary | list) ;

  list              -> "[" unary ("," unary)* "]" ;
  unary             -> "-"? primary ;
  primary           -> "true" | "false" | NUMBER | STRING | hexCode | enumeration ;

  hexCode           -> "#" IDENTIFIER ;
  enumeration       -> "enum" IDENTIFIER ;

  ancestry_selector -> simple_selector ">" (ancestory_selector | simple_selector) ;
  simple_selector   -> classSelector | attrSelector | nameSelector ;
  classSelector     -> "." IDENTIFIER ;
  nameSelector      -> "@" (IDENTIFIER | captureClause) ;
  attrSelector      -> "%" (IDENTIFIER | captureClause) ;
  captureClause     -> "(" IDENTIFIER+ ")" ;

]]