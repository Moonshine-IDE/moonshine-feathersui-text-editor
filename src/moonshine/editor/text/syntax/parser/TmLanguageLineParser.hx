package moonshine.editor.text.syntax.parser;

import moonshine.editor.text.syntax.tmlanguage.TmScopeStack;
import moonshine.editor.text.syntax.tmlanguage.TmLanguage;
import moonshine.editor.text.syntax.tmlanguage.TmLanguageTokenizer;

class TmLanguageLineParser implements ILineParser {
	public static final TM_DEFAULT:Int = 0x1;

	public static final TM_COMMENT:Int = 0x2;
	public static final TM_COMMENT__LINE:Int = 0x21;
	public static final TM_COMMENT__LINE__DOUBLE_SLASH:Int = 0x211;
	public static final TM_COMMENT__LINE__DOUBLE_DASH:Int = 0x212;
	public static final TM_COMMENT__LINE__NUMBER_SIGN:Int = 0x213;
	public static final TM_COMMENT__LINE__PERCENTAGE:Int = 0x214;
	public static final TM_COMMENT__BLOCK:Int = 0x22;
	public static final TM_COMMENT__BLOCK__DOCUMENTATION:Int = 0x221;

	public static final TM_CONSTANT:Int = 0x3;
	public static final TM_CONSTANT__NUMERIC:Int = 0x31;
	public static final TM_CONSTANT__CHARACTER:Int = 0x32;
	public static final TM_CONSTANT__CHARACTER__ESCAPE:Int = 0x321;
	public static final TM_CONSTANT__LANGUAGE:Int = 0x33;
	public static final TM_CONSTANT__OTHER:Int = 0x34;

	public static final TM_ENTITY:Int = 0x4;
	public static final TM_ENTITY__NAME:Int = 0x41;
	public static final TM_ENTITY__NAME__FUNCTION:Int = 0x411;
	public static final TM_ENTITY__NAME__TYPE:Int = 0x412;
	public static final TM_ENTITY__NAME__TAG:Int = 0x413;
	public static final TM_ENTITY__NAME__SECTION:Int = 0x414;
	public static final TM_ENTITY__NAME__CLASS:Int = 0x415;
	public static final TM_ENTITY__NAME__NAMESPACE:Int = 0x416;
	public static final TM_ENTITY__NAME__INTERFACE:Int = 0x417;
	public static final TM_ENTITY__NAME__SCOPE_RESOULTION:Int = 0x418;
	public static final TM_ENTITY__NAME__LABEL:Int = 0x419;
	public static final TM_ENTITY__OTHER:Int = 0x42;
	public static final TM_ENTITY__OTHER__INHERITED_CLASS:Int = 0x421;
	public static final TM_ENTITY__OTHER__ATTRIBUTE_NAME:Int = 0x422;

	public static final TM_INVALID:Int = 0x5;
	public static final TM_INVALID__ILLEGAL:Int = 0x51;
	public static final TM_INVALID__DEPRECATED:Int = 0x52;

	public static final TM_KEYWORD:Int = 0x6;
	public static final TM_KEYWORD__CONTROL:Int = 0x61;
	public static final TM_KEYWORD__CONTROL__CONDITIONAL:Int = 0x611;
	public static final TM_KEYWORD__CONTROL__IMPORT:Int = 0x612;
	public static final TM_KEYWORD__OPERATOR:Int = 0x62;
	public static final TM_KEYWORD__OPERATOR__ASSIGNMENT:Int = 0x621;
	public static final TM_KEYWORD__OPERATOR__ARITHMETIC:Int = 0x622;
	public static final TM_KEYWORD__OPERATOR__BITWISE:Int = 0x623;
	public static final TM_KEYWORD__OPERATOR__LOGICAL:Int = 0x624;
	public static final TM_KEYWORD__OPERATOR__WORD:Int = 0x625;
	public static final TM_KEYWORD__OTHER:Int = 0x63;

	public static final TM_MARKUP:Int = 0x7;
	public static final TM_MARKUP__UNDERLINE:Int = 0x71;
	public static final TM_MARKUP__UNDERLINE__LINK:Int = 0x711;
	public static final TM_MARKUP__BOLD:Int = 0x72;
	public static final TM_MARKUP__HEADING:Int = 0x73;
	public static final TM_MARKUP__ITALIC:Int = 0x74;
	public static final TM_MARKUP__LIST:Int = 0x75;
	public static final TM_MARKUP__LIST__NUMBERED:Int = 0x751;
	public static final TM_MARKUP__LIST__UNNUMBERED:Int = 0x752;
	public static final TM_MARKUP__QUOTE:Int = 0x76;
	public static final TM_MARKUP__RAW:Int = 0x77;
	public static final TM_MARKUP__OTHER:Int = 0x78;
	public static final TM_MARKUP__INSERTED:Int = 0x79;
	public static final TM_MARKUP__DELETED:Int = 0x7A;

	public static final TM_META:Int = 0x8;
	public static final TM_META__TAG:Int = 0x81;
	public static final TM_META__PROPERTY_NAME:Int = 0x82;

	public static final TM_PUNCTUATION:Int = 0x9;
	public static final TM_PUNCTUATION__DEFINITION:Int = 0x91;
	public static final TM_PUNCTUATION__DEFINITION__ANNOTATION:Int = 0x911;
	public static final TM_PUNCTUATION__DEFINITION__COMMENT:Int = 0x912;
	public static final TM_PUNCTUATION__DEFINITION__KEYWORD:Int = 0x913;
	public static final TM_PUNCTUATION__DEFINITION__STRING:Int = 0x914;
	public static final TM_PUNCTUATION__DEFINITION__VARIABLE:Int = 0x915;
	public static final TM_PUNCTUATION__SECTION:Int = 0x92;
	public static final TM_PUNCTUATION__SECTION__BLOCK:Int = 0x921;
	public static final TM_PUNCTUATION__SECTION__BRACES:Int = 0x922;
	public static final TM_PUNCTUATION__SECTION__BRACKETS:Int = 0x923;
	public static final TM_PUNCTUATION__SECTION__GROUP:Int = 0x924;
	public static final TM_PUNCTUATION__SECTION__INTERPOLATION:Int = 0x925;
	public static final TM_PUNCTUATION__SECTION__PARENS:Int = 0x926;

	public static final TM_STORAGE:Int = 0xA;
	public static final TM_STORAGE__TYPE:Int = 0xA1;
	public static final TM_STORAGE__MODIFIER:Int = 0xA2;

	public static final TM_STRING:Int = 0xB;
	public static final TM_STRING__QUOTED:Int = 0xB1;
	public static final TM_STRING__QUOTED__SINGLE:Int = 0xB11;
	public static final TM_STRING__QUOTED__DOUBLE:Int = 0xB12;
	public static final TM_STRING__QUOTED__TRIPLE:Int = 0xB13;
	public static final TM_STRING__QUOTED__OTHER:Int = 0xB14;
	public static final TM_STRING__UNQUOTED:Int = 0xB2;
	public static final TM_STRING__INTERPOLATED:Int = 0xB3;
	public static final TM_STRING__REGEXP:Int = 0xB4;
	public static final TM_STRING__OTHER:Int = 0xB5;

	public static final TM_SUPPORT:Int = 0xC;
	public static final TM_SUPPORT__FUNCTION:Int = 0xC1;
	public static final TM_SUPPORT__CLASS:Int = 0xC2;
	public static final TM_SUPPORT__TYPE:Int = 0xC3;
	public static final TM_SUPPORT__CONSTANT:Int = 0xC4;
	public static final TM_SUPPORT__VARIABLE:Int = 0xC5;
	public static final TM_SUPPORT__OTHER:Int = 0xC6;

	public static final TM_VARIABLE:Int = 0xD;
	public static final TM_VARIABLE__PARAMETER:Int = 0xD1;
	public static final TM_VARIABLE__LANGUAGE:Int = 0xD2;
	public static final TM_VARIABLE__OTHER:Int = 0xD3;

	/**
		Creates a new `TmLanguageLineParser` object.
	**/
	public function new(primaryLanguage:TmLanguage, otherLanguages:Array<TmLanguage> = null) {
		_primaryLanguage = primaryLanguage;
		_otherLanguages = otherLanguages;
	}

	private var _primaryLanguage:TmLanguage;
	private var _otherLanguages:Array<TmLanguage>;

	/**
		@see `ILineParser.defaultContext`
	**/
	@:flash.property
	public var defaultContext(get, never):Int;

	private function get_defaultContext():Int {
		return TM_DEFAULT;
	}

	/**
		@see `ILineParser.setContext()`
	**/
	public function setContext(newContext:Int):Void {
		// ignored
	}

	private var _stack:Map<Int, TmScopeStack> = [];

	/**
		@see `ILineParser.parse()`
	**/
	public function parse(sourceCode:String, startLine:Int, startChar:Int, endLine:Int, endChar:Int):Array<Int> {
		var tokenizer = new TmLanguageTokenizer(_primaryLanguage, _otherLanguages);
		var prevState = _stack.get(startLine);
		if (prevState == null) {
			prevState = new TmScopeStack();
			_stack.set(startLine, prevState);
		} else {
			prevState = prevState.clone();
		}
		var tokenized = tokenizer.tokenizeLine(sourceCode, prevState);
		_stack.set(startLine + 1, tokenized.stack);
		var result:Array<Int> = [];
		for (token in tokenized.tokens) {
			result.push(token.start);
			result.push(scopeNameToValue(token.scopes[token.scopes.length - 1]));
		}
		return result;
	}

	private function scopeNameToValue(scopeName:String):Int {
		var scopeParts = scopeName.split(".");
		return switch (scopeParts[0]) {
			case "comment": if (scopeParts.length == 1) {
					TM_COMMENT;
				} else switch (scopeParts[1]) {
					case "line": if (scopeParts.length == 2) {
							TM_COMMENT__LINE;
						} else switch (scopeParts[2]) {
							case "double-slash": TM_COMMENT__LINE__DOUBLE_SLASH;
							case "double-dash": TM_COMMENT__LINE__DOUBLE_DASH;
							case "number-sign": TM_COMMENT__LINE__NUMBER_SIGN;
							case "percentage": TM_COMMENT__LINE__PERCENTAGE;
							default: TM_COMMENT__LINE;
						};
					case "block": if (scopeParts.length == 2) {
							TM_COMMENT__BLOCK;
						} else switch (scopeParts[2]) {
							case "documentation": TM_COMMENT__BLOCK__DOCUMENTATION;
							default: TM_COMMENT__BLOCK;
						}
					default: TM_COMMENT;
				}
			case "constant":
				if (scopeParts.length == 1) {
					TM_CONSTANT;
				} else switch (scopeParts[1]) {
					case "character": if (scopeParts.length == 2) {
							TM_CONSTANT__CHARACTER;
						} else switch (scopeParts[2]) {
							case "escape": TM_CONSTANT__CHARACTER__ESCAPE;
							default: TM_CONSTANT__CHARACTER;
						}
					case "language": TM_CONSTANT__LANGUAGE;
					case "numeric": TM_CONSTANT__NUMERIC;
					case "other": TM_CONSTANT__OTHER;
					default: TM_CONSTANT;
				}
			case "entity":
				if (scopeParts.length == 1) {
					TM_ENTITY;
				} else switch (scopeParts[1]) {
					case "name": if (scopeParts.length == 2) {
							TM_ENTITY__NAME;
						} else switch (scopeParts[2]) {
							case "class": TM_ENTITY__NAME__CLASS;
							case "function": TM_ENTITY__NAME__FUNCTION;
							case "interface": TM_ENTITY__NAME__INTERFACE;
							case "label": TM_ENTITY__NAME__LABEL;
							case "namespace": TM_ENTITY__NAME__NAMESPACE;
							case "scope-resolution": TM_ENTITY__NAME__SCOPE_RESOULTION;
							case "tag": TM_ENTITY__NAME__TAG;
							case "type": TM_ENTITY__NAME__TYPE;
							default: TM_ENTITY__NAME;
						}
					case "other": if (scopeParts.length == 2) {
							TM_ENTITY__OTHER;
						} else switch (scopeParts[2]) {
							case "inherited-class": TM_ENTITY__OTHER__INHERITED_CLASS;
							case "attribute-name": TM_ENTITY__OTHER__ATTRIBUTE_NAME;
							default: TM_ENTITY__OTHER;
						}
					default: TM_ENTITY;
				}
			case "invalid":
				if (scopeParts.length == 1) {
					TM_INVALID;
				} else switch (scopeParts[1]) {
					case "illegal": TM_INVALID__ILLEGAL;
					case "deprecated": TM_INVALID__DEPRECATED;
					default: TM_INVALID;
				}
			case "keyword":
				if (scopeParts.length == 1) {
					TM_KEYWORD;
				} else switch (scopeParts[1]) {
					case "control": if (scopeParts.length == 2) {
							TM_KEYWORD__CONTROL;
						} else switch (scopeParts[2]) {
							case "conditional": TM_KEYWORD__CONTROL__CONDITIONAL;
							case "import": TM_KEYWORD__CONTROL__IMPORT;
							default: TM_KEYWORD__CONTROL;
						};
					case "operator": if (scopeParts.length == 2) {
							TM_KEYWORD__OPERATOR;
						} else switch (scopeParts[2]) {
							case "assignment": TM_KEYWORD__OPERATOR__ASSIGNMENT;
							case "arithmetic": TM_KEYWORD__OPERATOR__ARITHMETIC;
							case "bitwise": TM_KEYWORD__OPERATOR__BITWISE;
							case "logical": TM_KEYWORD__OPERATOR__LOGICAL;
							case "word": TM_KEYWORD__OPERATOR__WORD;
							default: TM_KEYWORD__OPERATOR;
						};
					case "other": TM_KEYWORD__OTHER;
					default: TM_KEYWORD;
				}
			case "markup": if (scopeParts.length == 1) {
					TM_MARKUP;
				} else switch (scopeParts[1]) {
					case "underline": if (scopeParts.length == 2) {
							TM_MARKUP__UNDERLINE;
						} else switch (scopeParts[2]) {
							case "link": TM_MARKUP__UNDERLINE__LINK;
							default: TM_MARKUP__UNDERLINE;
						}
					case "bold": TM_MARKUP__BOLD;
					case "heading": TM_MARKUP__HEADING;
					case "italic": TM_MARKUP__ITALIC;
					case "list": if (scopeParts.length == 2) {
							TM_MARKUP__LIST;
						} else switch (scopeParts[2]) {
							case "numbered": TM_MARKUP__LIST__NUMBERED;
							case "unnumbered": TM_MARKUP__LIST__UNNUMBERED;
							default: TM_MARKUP__LIST;
						};
					case "quote": TM_MARKUP__QUOTE;
					case "raw": TM_MARKUP__RAW;
					case "inserted": TM_MARKUP__INSERTED;
					case "deleted": TM_MARKUP__DELETED;
					case "other": TM_MARKUP__OTHER;
					default: TM_MARKUP;
				}
			case "meta":
				if (scopeParts.length == 1) {
					TM_META;
				} else switch (scopeParts[1]) {
					case "tag": TM_META__TAG;
					case "property-name": TM_META__PROPERTY_NAME;
					default: TM_META;
				}
			case "punctuation":
				if (scopeParts.length == 1) {
					TM_PUNCTUATION;
				} else switch (scopeParts[1]) {
					case "definition":
						if (scopeParts.length == 2) {
							TM_PUNCTUATION__DEFINITION;
						} else switch (scopeParts[2]) {
							case "annotation": TM_PUNCTUATION__DEFINITION__ANNOTATION;
							case "comment": TM_PUNCTUATION__DEFINITION__COMMENT;
							case "keyword": TM_PUNCTUATION__DEFINITION__KEYWORD;
							case "string": TM_PUNCTUATION__DEFINITION__STRING;
							case "variable": TM_PUNCTUATION__DEFINITION__VARIABLE;
							default: TM_PUNCTUATION;
						}
					case "section":
						if (scopeParts.length == 2) {
							TM_PUNCTUATION__SECTION;
						} else switch (scopeParts[2]) {
							case "block": TM_PUNCTUATION__SECTION__BLOCK;
							case "braces": TM_PUNCTUATION__SECTION__BRACES;
							case "brackets": TM_PUNCTUATION__SECTION__BRACKETS;
							case "group": TM_PUNCTUATION__SECTION__GROUP;
							case "interpolation": TM_PUNCTUATION__SECTION__INTERPOLATION;
							case "parens": TM_PUNCTUATION__SECTION__PARENS;
							default: TM_PUNCTUATION__SECTION;
						}
					default: TM_PUNCTUATION;
				}
			case "storage":
				if (scopeParts.length == 1) {
					TM_STORAGE;
				} else switch (scopeParts[1]) {
					case "type": TM_STORAGE__TYPE;
					case "modifier": TM_STORAGE__MODIFIER;
					default: TM_STORAGE;
				}
			case "string":
				if (scopeParts.length == 1) {
					TM_STRING;
				} else switch (scopeParts[1]) {
					case "quoted": if (scopeParts.length == 2) {
							TM_STRING__QUOTED;
						} else switch (scopeParts[2]) {
							case "single": TM_STRING__QUOTED__SINGLE;
							case "double": TM_STRING__QUOTED__DOUBLE;
							case "triple": TM_STRING__QUOTED__TRIPLE;
							case "other": TM_STRING__QUOTED__OTHER;
							default: TM_STRING__QUOTED;
						};
					case "unquoted": TM_STRING__UNQUOTED;
					case "interpolated": TM_STRING__INTERPOLATED;
					case "regexp": TM_STRING__REGEXP;
					case "other": TM_STRING__OTHER;
					default: TM_STRING;
				}
			case "support":
				if (scopeParts.length == 1) {
					TM_SUPPORT;
				} else switch (scopeParts[1]) {
					case "class": TM_SUPPORT__CLASS;
					case "constant": TM_SUPPORT__CONSTANT;
					case "function": TM_SUPPORT__FUNCTION;
					case "other": TM_SUPPORT__OTHER;
					case "type": TM_SUPPORT__TYPE;
					case "variable": TM_SUPPORT__VARIABLE;
					default: TM_SUPPORT;
				}
			case "variable":
				if (scopeParts.length == 1) {
					TM_VARIABLE;
				} else switch (scopeParts[1]) {
					case "language": TM_VARIABLE__LANGUAGE;
					case "parameter": TM_VARIABLE__PARAMETER;
					case "other": TM_VARIABLE__OTHER;
					default: TM_VARIABLE;
				}
			default: TM_DEFAULT;
		}
	}
}
