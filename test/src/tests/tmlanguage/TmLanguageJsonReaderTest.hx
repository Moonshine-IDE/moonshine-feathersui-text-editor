package tests.tmlanguage;

import moonshine.editor.text.syntax.tmlanguage.TmLanguageJsonReader;
import moonshine.editor.text.syntax.tmlanguage.TmLanguage;
import haxe.Json;
import utest.Assert;
import utest.Test;

class TmLanguageJsonReaderTest extends Test {
	public function testRootArrayInsteadOfObject():Void {
		var json = Json.parse('[]');
		var reader = new TmLanguageJsonReader(json);
		Assert.raises(() -> {
			reader.read();
		}, String);
	}

	public function testRootStringInsteadOfObject():Void {
		var json = Json.parse('\"hi\"');
		var reader = new TmLanguageJsonReader(json);
		Assert.raises(() -> {
			reader.read();
		}, String);
	}

	public function testRootFloatgInsteadOfObject():Void {
		var json = Json.parse('123.4');
		var reader = new TmLanguageJsonReader(json);
		Assert.raises(() -> {
			reader.read();
		}, String);
	}

	public function testMissingScopeName():Void {
		var json = Json.parse('{
	"patterns": []
}');
		var reader = new TmLanguageJsonReader(json);
		Assert.raises(() -> {
			reader.read();
		}, String);
	}

	public function testMissingPatterns():Void {
		var json = Json.parse('{
    "scopeName": "source.xyz"
}');
		var reader = new TmLanguageJsonReader(json);
		Assert.raises(() -> {
			reader.read();
		}, String);
	}

	public function testMinimumValid():Void {
		var json = Json.parse('{
	"scopeName": "source.xyz",
	"patterns": []
}');
		var reader = new TmLanguageJsonReader(json);
		var tmLanguage = reader.read();
		Assert.notNull(tmLanguage);
		Assert.equals("source.xyz", tmLanguage.scopeName);
		Assert.notNull(tmLanguage.patterns);
		Assert.equals(0, tmLanguage.patterns.length);
		Assert.isNull(tmLanguage.name);
		Assert.isNull(tmLanguage.fileTypes);
		Assert.isNull(tmLanguage.repository);
		Assert.isNull(tmLanguage.firstLineMatch);
		Assert.isNull(tmLanguage.foldingStartMarker);
		Assert.isNull(tmLanguage.foldingStopMarker);
	}

	public function testOptional():Void {
		var json = Json.parse('{
	"name": "XYZ Lang",
	"scopeName": "source.xyz",
	"foldingStartMarker": "\\\\{\\\\s*$",
	"foldingStopMarker": "^\\\\s*\\\\}",
	"firstLineMatch": "#!/usr/bin/env xyz",
	"fileTypes": ["xyz"],
	"patterns": [],
	"repository": {}
}');
		var reader = new TmLanguageJsonReader(json);
		var tmLanguage = reader.read();
		Assert.notNull(tmLanguage);
		Assert.equals("source.xyz", tmLanguage.scopeName);
		Assert.notNull(tmLanguage.patterns);
		Assert.equals(0, tmLanguage.patterns.length);
		Assert.equals("XYZ Lang", tmLanguage.name);
		Assert.notNull(tmLanguage.fileTypes);
		Assert.equals(1, tmLanguage.fileTypes.length);
		Assert.equals("xyz", tmLanguage.fileTypes[0]);
		// haxe doesn't let you compare regular expressions
		// and you can't get the pattern string out of one
		// Assert.equals(~/#!\/usr\/bin\/env xyz/, tmLanguage.firstLineMatch);
		// Assert.equals(~/\{\s*$/, tmLanguage.foldingStartMarker);
		// Assert.equals(~/^\s*\}/, tmLanguage.foldingStopMarker);
		Assert.notNull(tmLanguage.firstLineMatch);
		Assert.notNull(tmLanguage.foldingStartMarker);
		Assert.notNull(tmLanguage.foldingStopMarker);
		Assert.notNull(tmLanguage.repository);
	}

	public function testPatterns():Void {
		var json = Json.parse('{
	"scopeName": "source.xyz",
	"patterns": [
		{
			"name": "operator",
			"match": "[+\\\\-*/]"
		},
		{
			"name": "number",
			"match": "-?[0-9]+(\\\\.[0-9]+)?"
		}
	]
}');
		var reader = new TmLanguageJsonReader(json);
		var tmLanguage = reader.read();
		Assert.notNull(tmLanguage);
		Assert.notNull(tmLanguage.patterns);
		Assert.equals(2, tmLanguage.patterns.length);
		var pattern0 = tmLanguage.patterns[0];
		Assert.equals("operator", pattern0.name);
		Assert.notNull(pattern0.match);
		Assert.isNull(pattern0.begin);
		Assert.isNull(pattern0.end);
		Assert.isNull(pattern0.captures);
		Assert.isNull(pattern0.beginCaptures);
		Assert.isNull(pattern0.endCaptures);
		var pattern1 = tmLanguage.patterns[1];
		Assert.equals("number", pattern1.name);
		Assert.notNull(pattern1.match);
		Assert.isNull(pattern1.begin);
		Assert.isNull(pattern1.end);
		Assert.isNull(pattern1.captures);
		Assert.isNull(pattern1.beginCaptures);
		Assert.isNull(pattern1.endCaptures);
	}

	public function testNestedRepository():Void {
		var json = Json.parse('{
	"scopeName": "source.xyz",
	"patterns": [
		{ "include": "#word" },
		{ "include": "#block" },
		{
			"match": "x",
			"captures": {
				"0": { "patterns": [{ "include": "#word" }] }
			}
		}
	],
	"repository": {
		"word": { "name": "root.word", "match": "a" },
		"outer": { "name": "root.outer", "match": "b" },
		"block": {
			"begin": "\\\\{",
			"end": "\\\\}",
			"beginCaptures": {
				"0": { "patterns": [{ "include": "#word" }] }
			},
			"endCaptures": {
				"0": { "patterns": [{ "include": "#outer" }] }
			},
			"patterns": [
				{ "include": "#word" },
				{ "include": "#outer" },
				{ "include": "#deep" }
			],
			"repository": {
				"word": { "name": "nested.word", "match": "c" },
				"deep": {
					"patterns": [
						{ "include": "#word" }
					]
				}
			}
		}
	}
}');
		var reader = new TmLanguageJsonReader(json);
		var tmLanguage = reader.read();
		assertNestedRepository(tmLanguage);
	}

	private function assertNestedRepository(tmLanguage:TmLanguage):Void {
		Assert.notNull(tmLanguage.patterns);
		Assert.equals(3, tmLanguage.patterns.length);
		// root patterns see only the root repository
		Assert.equals("root.word", tmLanguage.patterns[0].name);
		var block = tmLanguage.patterns[1];
		Assert.equals("block", block.repositoryKey);
		Assert.notNull(block.repository);
		Assert.notNull(block.patterns);
		Assert.equals(3, block.patterns.length);
		// the nested repository shadows the root repository
		Assert.equals("nested.word", block.patterns[0].name);
		// falls back to the root repository
		Assert.equals("root.outer", block.patterns[1].name);
		// patterns in the nested repository see the nested repository too
		var deep = block.patterns[2];
		Assert.equals("deep", deep.repositoryKey);
		Assert.notNull(deep.patterns);
		Assert.equals(1, deep.patterns.length);
		Assert.equals("nested.word", deep.patterns[0].name);
		Assert.equals("root.word", tmLanguage.repository.get("word").name);
		// capture patterns see the same repositories as their pattern
		var beginCapture = block.beginCaptures.get("0");
		Assert.notNull(beginCapture.patterns);
		Assert.equals(1, beginCapture.patterns.length);
		Assert.equals("nested.word", beginCapture.patterns[0].name);
		var endCapture = block.endCaptures.get("0");
		Assert.notNull(endCapture.patterns);
		Assert.equals(1, endCapture.patterns.length);
		Assert.equals("root.outer", endCapture.patterns[0].name);
		var rootCapture = tmLanguage.patterns[2].captures.get("0");
		Assert.notNull(rootCapture.patterns);
		Assert.equals(1, rootCapture.patterns.length);
		Assert.equals("root.word", rootCapture.patterns[0].name);
	}
}
