package tests.tmlanguage;

import moonshine.editor.text.syntax.tmlanguage.TmLanguageTokenizer;
import moonshine.editor.text.syntax.tmlanguage.TmLanguageJsonReader;
import moonshine.editor.text.syntax.tmlanguage.TmLanguageToken;
import haxe.Json;
import utest.Assert;
import utest.Test;

class TmLanguageTokenizerTest extends Test {
	private static final STRING_GRAMMAR = '{
	"scopeName": "source.test",
	"patterns": [
		{
			"begin": "\\"",
			"beginCaptures": {"0": {"name": "punctuation.definition.string.begin.test"}},
			"end": "\\"",
			"endCaptures": {"0": {"name": "punctuation.definition.string.end.test"}},
			"name": "string.quoted.double.test",
			"patterns": [
				{"match": "\\\\\\\\.", "name": "constant.character.escape.test"}
			]
		}
	]
}';
	private static final HTML_GRAMMAR = '{
	"scopeName": "text.html.test",
	"patterns": [
		{
			"begin": "<style>",
			"end": "</style>",
			"name": "meta.embedded.block.css.test",
			"patterns": [{"include": "source.css.test"}]
		},
		{
			"begin": "<b>",
			"end": "</b>",
			"name": "meta.bold.test",
			"patterns": [{"include": "source.css.test#property"}, {"include": "$$self"}]
		}
	]
}';

	private static final CSS_GRAMMAR = '{
	"scopeName": "source.css.test",
	"patterns": [
		{"include": "#property"},
		{"begin": "\\\\{", "end": "\\\\}", "name": "meta.block.css.test", "patterns": [{"include": "$$self"}]}
	],
	"repository": {
		"property": {"match": "color", "name": "support.type.property-name.css.test"}
	}
}';

	private static final CAPTURE_PATTERNS_GRAMMAR = '{
	"scopeName": "source.test",
	"patterns": [
		{
			"match": "let ([a-z]+)",
			"name": "meta.let.test",
			"captures": {
				"1": {
					"name": "entity.name.test",
					"patterns": [{"include": "#vowel"}, {"match": "c =", "name": "beyond.capture.test"}]
				}
			}
		},
		{
			"begin": "<([a-z]+)>",
			"beginCaptures": {"1": {"patterns": [{"match": "b", "name": "begin.b.test"}]}},
			"end": "</([a-z]+)>",
			"endCaptures": {"1": {"patterns": [{"match": "b", "name": "end.b.test"}]}},
			"name": "meta.tag.test"
		},
		{
			"match": "y+",
			"name": "y.test",
			"captures": {"0": {"patterns": [{"include": "$$self"}]}}
		}
	],
	"repository": {
		"vowel": {"match": "[aeiou]", "name": "vowel.test"}
	}
}';

	private function tokenizeEmbedded(text:String, includeCss:Bool):Array<TmLanguageToken> {
		var html = new TmLanguageJsonReader(Json.parse(HTML_GRAMMAR)).read();
		var css = new TmLanguageJsonReader(Json.parse(CSS_GRAMMAR)).read();
		return new TmLanguageTokenizer(html, includeCss ? [css] : null).tokenize(text);
	}

	private function tokenize(grammar:String, text:String):Array<TmLanguageToken> {
		var tmLanguage = new TmLanguageJsonReader(Json.parse(grammar)).read();
		return new TmLanguageTokenizer(tmLanguage).tokenize(text);
	}

	private function hasScopeAt(ranges:Array<TmLanguageToken>, scope:String, index:Int):Bool {
		for (range in ranges) {
			if (range.scopes.contains(scope) && range.start <= index && index < range.end) {
				return true;
			}
		}
		return false;
	}

	public function testBeginEndWithCapturesOnMultipleLines():Void {
		var text = 'x = "hello\nworld";';
		var ranges = tokenize(STRING_GRAMMAR, text);
		var stringStart = text.indexOf('"');
		var stringEnd = text.lastIndexOf('"') + 1;
		for (i in stringStart...stringEnd) {
			Assert.isTrue(hasScopeAt(ranges, "string.quoted.double.test", i), 'Missing string scope at index $i');
		}
		Assert.isFalse(hasScopeAt(ranges, "string.quoted.double.test", 0));
		Assert.isFalse(hasScopeAt(ranges, "string.quoted.double.test", stringEnd));
		Assert.isTrue(hasScopeAt(ranges, "punctuation.definition.string.begin.test", stringStart));
		Assert.isTrue(hasScopeAt(ranges, "punctuation.definition.string.end.test", stringEnd - 1));
	}

	public function testBeginEndWithSubPatternMatch():Void {
		var text = '"a\\tb"';
		var ranges = tokenize(STRING_GRAMMAR, text);
		for (i in 0...text.length) {
			Assert.isTrue(hasScopeAt(ranges, "string.quoted.double.test", i), 'Missing string scope at index $i');
		}
		Assert.isTrue(hasScopeAt(ranges, "constant.character.escape.test", 2));
		Assert.isTrue(hasScopeAt(ranges, "constant.character.escape.test", 3));
		Assert.isFalse(hasScopeAt(ranges, "constant.character.escape.test", 1));
	}

	public function testEscapeSequencesInString():Void {
		// "a\tb\nc\\d\"e"
		var text = '"a\\tb\\nc\\\\d\\"e"';
		var ranges = tokenize(STRING_GRAMMAR, text);
		for (i in 0...text.length) {
			Assert.isTrue(hasScopeAt(ranges, "string.quoted.double.test", i), 'Missing string scope at index $i');
		}
		// \t, \n, \\, and \" are each highlighted as escape sequences
		var escapeIndices = [2, 3, 5, 6, 8, 9, 11, 12];
		for (i in 0...text.length) {
			var expected = escapeIndices.contains(i);
			Assert.equals(expected, hasScopeAt(ranges, "constant.character.escape.test", i), 'Unexpected escape scope at index $i');
		}
		// the escaped quote does not end the string
		Assert.isFalse(hasScopeAt(ranges, "punctuation.definition.string.end.test", 12));
		Assert.isTrue(hasScopeAt(ranges, "punctuation.definition.string.end.test", text.length - 1));
	}

	public function testEmptyMatchPatternIsIgnored():Void {
		var grammar = '{
	"scopeName": "source.test",
	"patterns": [
		{
			"begin": "\'",
			"end": "\'",
			"name": "string.quoted.single.test",
			"patterns": [
				{"match": "", "name": "constant.character.escape.test"},
				{"match": "x", "name": "keyword.test"}
			]
		}
	]
}';
		var text = "'axb\ncd'";
		var ranges = tokenize(grammar, text);
		for (i in 0...text.length) {
			if (text.charAt(i) == "\n") {
				continue;
			}
			Assert.isTrue(hasScopeAt(ranges, "string.quoted.single.test", i), 'Missing string scope at index $i');
		}
		Assert.isTrue(hasScopeAt(ranges, "keyword.test", 2));
		Assert.isFalse(hasScopeAt(ranges, "constant.character.escape.test", 1));
	}

	public function testZeroWidthBeginAndEndDoNotLoopForever():Void {
		var grammar = '{
	"scopeName": "source.test",
	"patterns": [
		{
			"begin": "(?=x)",
			"end": "(?=x)",
			"name": "meta.test"
		},
		{"match": "y", "name": "keyword.test"}
	]
}';
		var text = "xy\ny";
		// would never return, if not handled
		var ranges = tokenize(grammar, text);
		// stays in the begin/end pattern for the rest of the line,
		// instead of popping and matching begin again
		Assert.isTrue(hasScopeAt(ranges, "meta.test", 0));
		Assert.isTrue(hasScopeAt(ranges, "meta.test", 1));
		Assert.isFalse(hasScopeAt(ranges, "keyword.test", 1));
	}

	public function testZeroWidthBeginThatIncludesItselfDoesNotLoopForever():Void {
		var grammar = '{
	"scopeName": "source.test",
	"patterns": [
		{"include": "#nested"},
		{"match": "y", "name": "keyword.test"}
	],
	"repository": {
		"nested": {
			"begin": "(?=x)",
			"end": "z",
			"name": "meta.test",
			"patterns": [
				{"include": "#nested"}
			]
		}
	}
}';
		var text = "xy";
		// would never return, if not handled
		var ranges = tokenize(grammar, text);
		Assert.isTrue(hasScopeAt(ranges, "meta.test", 0));
		Assert.isTrue(hasScopeAt(ranges, "meta.test", 1));
		// the duplicate is not pushed, so the scope appears only once
		var rangesAt1 = ranges.filter(range -> range.start <= 1 && 1 < range.end);
		Assert.equals(1, rangesAt1.length);
		Assert.equals(1, rangesAt1[0].scopes.filter(scope -> scope == "meta.test").length);
	}

	public function testRangesDoNotOverlap():Void {
		var text = 'x = "a\\tb
c";
"d"';
		var ranges = tokenize(STRING_GRAMMAR, text);
		// every character is covered by exactly one range
		var expectedStart = 0;
		for (range in ranges) {
			Assert.equals(expectedStart, range.start);
			Assert.isTrue(range.end > range.start);
			expectedStart = range.end;
		}
		Assert.equals(text.length, expectedStart);
	}

	public function testScopesAreOrderedFromOuterToInner():Void {
		// "a\tb"
		var text = '"a\\tb"';
		var ranges = tokenize(STRING_GRAMMAR, text);
		var expected:Array<{start:Int, end:Int, scopes:Array<String>}> = [
			{
				start: 0,
				end: 1,
				scopes: [
					"source.test",
					"string.quoted.double.test",
					"punctuation.definition.string.begin.test"
				]
			},
			{start: 1, end: 2, scopes: ["source.test", "string.quoted.double.test"]},
			{start: 2, end: 4, scopes: ["source.test", "string.quoted.double.test", "constant.character.escape.test"]},
			{start: 4, end: 5, scopes: ["source.test", "string.quoted.double.test"]},
			{
				start: 5,
				end: 6,
				scopes: [
					"source.test",
					"string.quoted.double.test",
					"punctuation.definition.string.end.test"
				]
			},
		];
		Assert.equals(expected.length, ranges.length);
		for (i in 0...expected.length) {
			Assert.equals(expected[i].start, ranges[i].start);
			Assert.equals(expected[i].end, ranges[i].end);
			Assert.same(expected[i].scopes, ranges[i].scopes);
		}
	}

	public function testIncludeEmbeddedLanguage():Void {
		var text = 'color <style>{ color }</style> color';
		var ranges = tokenizeEmbedded(text, true);
		var inner = text.indexOf("color", 1);
		Assert.isTrue(hasScopeAt(ranges, "support.type.property-name.css.test", inner));
		Assert.isTrue(hasScopeAt(ranges, "meta.embedded.block.css.test", inner));
		// $self inside the CSS grammar refers to the CSS grammar
		Assert.isTrue(hasScopeAt(ranges, "meta.block.css.test", inner));
		// outside of the <style> tag, CSS doesn't apply
		Assert.isFalse(hasScopeAt(ranges, "support.type.property-name.css.test", 0));
		Assert.isFalse(hasScopeAt(ranges, "support.type.property-name.css.test", text.lastIndexOf("color")));
	}

	public function testIncludeEmbeddedLanguageAcrossLines():Void {
		var text = '<style>\ncolor\n</style>\ncolor';
		var ranges = tokenizeEmbedded(text, true);
		Assert.isTrue(hasScopeAt(ranges, "support.type.property-name.css.test", text.indexOf("color")));
		Assert.isFalse(hasScopeAt(ranges, "support.type.property-name.css.test", text.lastIndexOf("color")));
	}

	public function testIncludeEmbeddedLanguageRepositoryKey():Void {
		var text = '<b>color <b>color</b></b>';
		var ranges = tokenizeEmbedded(text, true);
		var first = text.indexOf("color");
		var second = text.lastIndexOf("color");
		Assert.isTrue(hasScopeAt(ranges, "support.type.property-name.css.test", first));
		Assert.isTrue(hasScopeAt(ranges, "support.type.property-name.css.test", second));
		// $self inside the HTML grammar refers to the HTML grammar
		Assert.isTrue(hasScopeAt(ranges, "meta.bold.test", second));
		Assert.isFalse(hasScopeAt(ranges, "meta.embedded.block.css.test", first));
	}

	public function testMissingEmbeddedLanguageIsIgnored():Void {
		var text = '<style>color</style>';
		var ranges = tokenizeEmbedded(text, false);
		Assert.isTrue(hasScopeAt(ranges, "meta.embedded.block.css.test", text.indexOf("color")));
		Assert.isFalse(hasScopeAt(ranges, "support.type.property-name.css.test", text.indexOf("color")));
	}

	public function testCapturePatterns():Void {
		var text = 'let abc = 1';
		var ranges = tokenize(CAPTURE_PATTERNS_GRAMMAR, text);
		var nameStart = text.indexOf("abc");
		for (i in nameStart...nameStart + 3) {
			Assert.isTrue(hasScopeAt(ranges, "entity.name.test", i), 'Missing capture scope at index $i');
			Assert.isTrue(hasScopeAt(ranges, "meta.let.test", i), 'Missing match scope at index $i');
		}
		// the include is resolved from the repository
		Assert.isTrue(hasScopeAt(ranges, "vowel.test", nameStart));
		Assert.isFalse(hasScopeAt(ranges, "vowel.test", nameStart + 1));
		Assert.isFalse(hasScopeAt(ranges, "vowel.test", nameStart + 2));
	}

	public function testCapturePatternsDoNotMatchBeyondCapture():Void {
		var text = 'let abc = 1';
		var ranges = tokenize(CAPTURE_PATTERNS_GRAMMAR, text);
		Assert.isFalse(hasScopeAt(ranges, "beyond.capture.test", text.indexOf("c =")));
	}

	public function testBeginEndCapturePatterns():Void {
		var text = '<b>\nb\n</b>';
		var ranges = tokenize(CAPTURE_PATTERNS_GRAMMAR, text);
		Assert.isTrue(hasScopeAt(ranges, "begin.b.test", text.indexOf("b")));
		Assert.isFalse(hasScopeAt(ranges, "end.b.test", text.indexOf("b")));
		var content = text.indexOf("\nb") + 1;
		Assert.isTrue(hasScopeAt(ranges, "meta.tag.test", content));
		Assert.isFalse(hasScopeAt(ranges, "begin.b.test", content));
		Assert.isFalse(hasScopeAt(ranges, "end.b.test", content));
		var endB = text.lastIndexOf("b");
		Assert.isTrue(hasScopeAt(ranges, "end.b.test", endB));
		Assert.isFalse(hasScopeAt(ranges, "begin.b.test", endB));
	}

	public function testCapturePatternsThatMatchCaptureAgainDoNotRecurseForever():Void {
		var text = 'yyy';
		var ranges = tokenize(CAPTURE_PATTERNS_GRAMMAR, text);
		for (i in 0...text.length) {
			Assert.isTrue(hasScopeAt(ranges, "y.test", i), 'Missing scope at index $i');
		}
	}

	private static final ORDER_GRAMMAR = '{
	"scopeName": "source.test",
	"patterns": [
		{"include": "#keyword"},
		{"match": "[a-z]+", "name": "variable.test"}
	],
	"repository": {
		"keyword": {"patterns": [{"match": "fun", "name": "keyword.test"}]}
	}
}';

	public function testFirstPatternWinsAtSameColumn():Void {
		// the shorter zero-width begin of an earlier pattern beats a longer
		// match of a later pattern
		var grammar = '{
	"scopeName": "source.test",
	"patterns": [
		{"begin": "(?=fun)", "end": "(?<=fun)", "name": "meta.fun.test", "patterns": [{"match": "fun", "name": "keyword.test"}]},
		{"match": "[a-z]+", "name": "variable.test"}
	]
}';
		var ranges = tokenize(grammar, 'fun');
		Assert.isTrue(hasScopeAt(ranges, "meta.fun.test", 0));
		Assert.isTrue(hasScopeAt(ranges, "keyword.test", 0));
		Assert.isFalse(hasScopeAt(ranges, "variable.test", 0));
	}

	public function testIncludedPatternsKeepTheirPlaceInOrder():Void {
		// the include comes first, so its pattern beats the later match,
		// even though the later match is longer
		var text = 'funny';
		var ranges = tokenize(ORDER_GRAMMAR, text);
		Assert.isTrue(hasScopeAt(ranges, "keyword.test", 0));
		Assert.isFalse(hasScopeAt(ranges, "variable.test", 0));
	}

	public function testMissingCaptureGroupIsIgnored():Void {
		// the begin has no group 1, which throws on some targets instead of
		// returning null
		var grammar = '{
	"scopeName": "source.test",
	"patterns": [
		{"match": "\\\\{"},
		{"begin": "(?<=\\\\{)", "beginCaptures": {"1": {"name": "punctuation.test"}}, "end": "\\\\}", "name": "meta.block.test", "patterns": [
			{"match": "x", "name": "variable.test"}
		]}
	]
}';
		var text = '{x}';
		var ranges = tokenize(grammar, text);
		Assert.isFalse(hasScopeAt(ranges, "meta.block.test", text.indexOf("{")));
		Assert.isTrue(hasScopeAt(ranges, "meta.block.test", text.indexOf("x")));
		Assert.isTrue(hasScopeAt(ranges, "variable.test", text.indexOf("x")));
		Assert.isFalse(hasScopeAt(ranges, "punctuation.test", text.indexOf("x")));
	}
}
