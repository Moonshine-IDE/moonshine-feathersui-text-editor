package tests.tmlanguage;

import moonshine.editor.text.syntax.tmlanguage.TmLanguageXmlReader;
import moonshine.editor.text.syntax.tmlanguage.TmLanguage;
import utest.Assert;
import utest.Test;

class TmLanguageXmlReaderTest extends Test {
	public function testRootNotPlist():Void {
		var xml = Xml.parse('<qlist></qlist>');
		var reader = new TmLanguageXmlReader(xml);
		Assert.raises(() -> {
			reader.read();
		}, String);
	}

	public function testMissingPlistDict():Void {
		var xml = Xml.parse('<plist version="1.0"></plist>');
		var reader = new TmLanguageXmlReader(xml);
		Assert.raises(() -> {
			reader.read();
		}, String);
	}

	public function testMissingScopeName():Void {
		var xml = Xml.parse('<plist version="1.0">
<dict>
	<key>patterns</key>
	<array>
    </array>
</dict>
</plist>');
		var reader = new TmLanguageXmlReader(xml);
		Assert.raises(() -> {
			reader.read();
		}, String);
	}

	public function testMissingPatterns():Void {
		var xml = Xml.parse('<plist version="1.0">
<dict>
    <key>scopeName</key>
	<string>source.xyz</string>
</dict>
</plist>');
		var reader = new TmLanguageXmlReader(xml);
		Assert.raises(() -> {
			reader.read();
		}, String);
	}

	public function testMinimumValid():Void {
		var xml = Xml.parse('<plist version="1.0">
<dict>
    <key>scopeName</key>
	<string>source.xyz</string>
	<key>patterns</key>
	<array>
    </array>
</dict>
</plist>');
		var reader = new TmLanguageXmlReader(xml);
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
		var xml = Xml.parse('<plist version="1.0">
<dict>
    <key>name</key>
	<string>XYZ Lang</string>
    <key>scopeName</key>
	<string>source.xyz</string>
    <key>foldingStartMarker</key>
	<string>\\{\\s*$</string>
    <key>foldingStopMarker</key>
	<string>^\\s*\\}</string>
    <key>firstLineMatch</key>
	<string>#!/usr/bin/env xyz</string>
	<key>fileTypes</key>
	<array>
		<string>xyz</string>
    </array>
	<key>patterns</key>
	<array>
    </array>
    <key>repository</key>
	<dict>
    </dict>
</dict>
</plist>');
		var reader = new TmLanguageXmlReader(xml);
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
		var xml = Xml.parse('<plist version="1.0">
<dict>
    <key>scopeName</key>
	<string>source.xyz</string>
	<key>patterns</key>
	<array>
        <dict>
            <key>name</key>
            <string>operator</string>
            <key>match</key>
            <string>[+\\-*/]</string>
        </dict>
        <dict>
            <key>name</key>
            <string>number</string>
            <key>match</key>
            <string>-?[0-9]+(\\.[0-9]+)?</string>
        </dict>
    </array>
</dict>
</plist>');
		var reader = new TmLanguageXmlReader(xml);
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
		var xml = Xml.parse('<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0">
<dict>
	<key>scopeName</key>
	<string>source.xyz</string>
	<key>patterns</key>
	<array>
		<dict><key>include</key><string>#word</string></dict>
		<dict><key>include</key><string>#block</string></dict>
		<dict>
			<key>match</key>
			<string>x</string>
			<key>captures</key>
			<dict>
				<key>0</key>
				<dict>
					<key>patterns</key>
					<array>
						<dict><key>include</key><string>#word</string></dict>
					</array>
				</dict>
			</dict>
		</dict>
	</array>
	<key>repository</key>
	<dict>
		<key>word</key>
		<dict><key>name</key><string>root.word</string><key>match</key><string>a</string></dict>
		<key>outer</key>
		<dict><key>name</key><string>root.outer</string><key>match</key><string>b</string></dict>
		<key>block</key>
		<dict>
			<key>begin</key>
			<string>\\{</string>
			<key>end</key>
			<string>\\}</string>
			<key>beginCaptures</key>
			<dict>
				<key>0</key>
				<dict>
					<key>patterns</key>
					<array>
						<dict><key>include</key><string>#word</string></dict>
					</array>
				</dict>
			</dict>
			<key>endCaptures</key>
			<dict>
				<key>0</key>
				<dict>
					<key>patterns</key>
					<array>
						<dict><key>include</key><string>#outer</string></dict>
					</array>
				</dict>
			</dict>
			<key>patterns</key>
			<array>
				<dict><key>include</key><string>#word</string></dict>
				<dict><key>include</key><string>#outer</string></dict>
				<dict><key>include</key><string>#deep</string></dict>
			</array>
			<key>repository</key>
			<dict>
				<key>word</key>
				<dict><key>name</key><string>nested.word</string><key>match</key><string>c</string></dict>
				<key>deep</key>
				<dict>
					<key>patterns</key>
					<array>
						<dict><key>include</key><string>#word</string></dict>
					</array>
				</dict>
			</dict>
		</dict>
	</dict>
</dict>
</plist>');
		var reader = new TmLanguageXmlReader(xml);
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
