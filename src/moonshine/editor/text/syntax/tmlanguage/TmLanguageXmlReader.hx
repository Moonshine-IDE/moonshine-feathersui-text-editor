/*
	Licensed under the Apache License, Version 2.0 (the "License");
	you may not use this file except in compliance with the License.
	You may obtain a copy of the License at

	http://www.apache.org/licenses/LICENSE-2.0

	Unless required by applicable law or agreed to in writing, software
	distributed under the License is distributed on an "AS IS" BASIS,
	WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
	See the License for the specific language governing permissions and
	limitations under the License

	No warranty of merchantability or fitness of any kind.
	Use this software at your own risk.
 */

package moonshine.editor.text.syntax.tmlanguage;

import haxe.Constraints.IMap;

/**
	Reader for TextMate grammars that accepts the XML file format.
**/
class TmLanguageXmlReader implements ITmLanguageReader {
	private static final FLAGS_PATTERN = ~/\(\?([a-zA-Z]+)\)/;
	private static final WHITESPACE_PATTERN = ~/\s+/g;

	private var xml:Xml;

	public function new(xml:Xml) {
		this.xml = xml;
	}

	public function read():TmLanguage {
		var plistElement = xml.firstElement();
		if (plistElement.nodeName != "plist") {
			throw 'Invalid element. Expected "plist". Got "${plistElement.nodeName}".';
		}
		var dictElement = plistElement.firstElement();
		if (dictElement == null) {
			throw 'Missing plist dict element.';
		}
		if (dictElement.nodeName != "dict") {
			throw 'Invalid element. Expected "dict". Got "${dictElement.nodeName}".';
		}
		var result = new TmLanguage();
		var dict = parsePlistDictElement(dictElement);
		if (dict.exists("name")) {
			result.name = dict.get("name");
		}
		if (dict.exists("scopeName")) {
			result.scopeName = dict.get("scopeName");
		} else {
			throw 'Missing name element.';
		}
		if (dict.exists("fileTypes")) {
			var fileTypes:Array<Dynamic> = Std.downcast(dict.get("fileTypes"), Array);
			if (fileTypes == null) {
				throw "Invalid fileTypes";
			}
			result.fileTypes = fileTypes.map(item -> {
				if ((item is String)) {
					return item;
				}
				throw "Invalid fileType: " + Std.string(item);
			});
		}
		if (dict.exists("foldingStartMarker")) {
			var foldingStartMarkerText = cast(dict.get("foldingStartMarker"), String);
			if (foldingStartMarkerText.length > 0) {
				result.foldingStartMarker = parseRegularExpression(foldingStartMarkerText);
			}
		}
		if (dict.exists("foldingStopMarker")) {
			var foldingStopMarkerText = cast(dict.get("foldingStopMarker"), String);
			if (foldingStopMarkerText.length > 0) {
				result.foldingStopMarker = parseRegularExpression(foldingStopMarkerText);
			}
		}
		if (dict.exists("firstLineMatch")) {
			var firstLineMatchText = cast(dict.get("firstLineMatch"), String);
			if (firstLineMatchText.length > 0) {
				result.firstLineMatch = parseRegularExpression(firstLineMatchText);
			}
		}
		if (dict.exists("repository")) {
			var repository:IMap<String, Any> = cast(dict.get("repository") : Map<String, Any>);
			if (!(repository is IMap)) {
				throw "Invalid repository";
			}
			var repositoryPatterns:Map<String, TmLanguagePattern> = [];
			for (key => value in repository) {
				if (!(value is IMap)) {
					throw 'Invalid respostory value for key "${key}"';
				}
				var pattern = parsePatternDict(value);
				pattern.repositoryKey = key;
				repositoryPatterns.set(key, pattern);
			}
			result.repository = repositoryPatterns;
		}
		var rootScopes = result.repository != null ? [result.repository] : [];
		resolveIncludesInRepository(result.repository, rootScopes);
		if (dict.exists("patterns")) {
			var patterns:Array<Any> = Std.downcast(dict.get("patterns"), Array);
			if (patterns == null) {
				throw "Invalid patterns";
			}
			result.patterns = patterns.map(item -> parsePatternDict(item));
		} else {
			throw 'Missing patterns element.';
		}
		result.patterns = resolveIncludesInPatterns(result.patterns, rootScopes);
		return result;
	}

	private function resolveIncludesInRepository(repository:Map<String, TmLanguagePattern>, scopes:Array<Map<String, TmLanguagePattern>>):Void {
		if (repository == null) {
			return;
		}
		for (key => value in repository) {
			var pattern = resolveIncludesInPattern(value, scopes);
			if (pattern == null) {
				continue;
			}
			repository.set(key, pattern);
		}
	}

	private function resolveIncludesInPatterns(patterns:Array<TmLanguagePattern>, scopes:Array<Map<String, TmLanguagePattern>>):Array<TmLanguagePattern> {
		if (patterns == null) {
			return null;
		}
		return patterns.map(pattern -> resolveIncludesInPattern(pattern, scopes)).filter(pattern -> pattern != null);
	}

	private function resolveIncludesInCaptures(captures:Map<String, TmLanguagePatternCapture>, scopes:Array<Map<String, TmLanguagePattern>>):Void {
		if (captures == null) {
			return;
		}
		for (capture in captures) {
			capture.patterns = resolveIncludesInPatterns(capture.patterns, scopes);
		}
	}

	/**
		Resolves an include that references a repository key (like "#key").
		The repositories in scope are searched from innermost to outermost,
		where a pattern's own repository is in scope for its nested patterns,
		its capture patterns, and the patterns in that repository.
	**/
	private function resolveIncludesInPattern(pattern:TmLanguagePattern, scopes:Array<Map<String, TmLanguagePattern>>):TmLanguagePattern {
		if (pattern.include == null || !StringTools.startsWith(pattern.include, "#")) {
			var innerScopes = scopes;
			if (pattern.repository != null) {
				innerScopes = [pattern.repository].concat(scopes);
				resolveIncludesInRepository(pattern.repository, innerScopes);
			}
			pattern.patterns = resolveIncludesInPatterns(pattern.patterns, innerScopes);
			resolveIncludesInCaptures(pattern.captures, innerScopes);
			resolveIncludesInCaptures(pattern.beginCaptures, innerScopes);
			resolveIncludesInCaptures(pattern.endCaptures, innerScopes);
			return pattern;
		}
		if (scopes.length == 0) {
			return pattern;
		}
		var include = pattern.include.substr(1);
		for (repository in scopes) {
			var included = repository.get(include);
			if (included != null) {
				return included;
			}
		}
		trace('Warning: Missing include "${pattern.include}"');
		return null;
	}

	private function parseRegularExpression(text:String):EReg {
		var flags:String = "";
		if (FLAGS_PATTERN.match(text)) {
			flags = FLAGS_PATTERN.matched(1);
			text = text.substr(FLAGS_PATTERN.matched(0).length);
			var index = flags.indexOf("x");
			if (index != -1) {
				flags = flags.substring(0, index) + flags.substring(index + 1);
				text = removeExtendedFlag(text);
			}
		}
		if (StringTools.startsWith(text, "(?<")) {
			var lookbehindEnd = findLookbehindEnd(text);
			text = text.substr(lookbehindEnd + 1);
		}
		return new EReg(text, flags);
	}

	private function parseLookbehindPositive(text:String):EReg {
		var flags:String = "";
		if (FLAGS_PATTERN.match(text)) {
			flags = FLAGS_PATTERN.matched(1);
			text = text.substr(FLAGS_PATTERN.matched(0).length);
			var index = flags.indexOf("x");
			if (index != -1) {
				flags = flags.substring(0, index) + flags.substring(index + 1);
				text = removeExtendedFlag(text);
			}
		}
		if (StringTools.startsWith(text, "(?<=")) {
			var lookbehindEnd = findLookbehindEnd(text);
			text = text.substring(4, lookbehindEnd);
			return new EReg(text + "$", flags);
		}
		return null;
	}

	private function parseLookbehindNegative(text:String):EReg {
		var flags:String = "";
		if (FLAGS_PATTERN.match(text)) {
			flags = FLAGS_PATTERN.matched(1);
			text = text.substr(FLAGS_PATTERN.matched(0).length);
			var index = flags.indexOf("x");
			if (index != -1) {
				flags = flags.substring(0, index) + flags.substring(index + 1);
				text = removeExtendedFlag(text);
			}
		}
		if (StringTools.startsWith(text, "(?<!")) {
			var lookbehindEnd = findLookbehindEnd(text);
			text = text.substring(4, lookbehindEnd);
			return new EReg(text + "$", flags);
		}
		return null;
	}

	private function removeExtendedFlag(text:String):String {
		var lines = text.split("\n").map(line -> {
			// remove comments
			var commentIndex = line.lastIndexOf("#");
			if (commentIndex != -1 && (commentIndex == 0 || line.charAt(commentIndex - 1) != "\\")) {
				line = line.substr(0, commentIndex);
			}
			// remove whitespace because it would become significant
			line = WHITESPACE_PATTERN.replace(line, "");
			return line;
		});
		text = lines.join("\n");
		return text;
	}

	private function findLookbehindEnd(text:String):Int {
		var parenCount:Int = 1;
		var squareCount:Int = 0;
		var prev:String = null;
		for (i in 4...text.length) {
			var current = text.charAt(i);
			if (current == "[" && (prev == null || prev != "\\")) {
				squareCount++;
			} else if (current == "]" && (prev == null || prev != "\\")) {
				squareCount--;
			} else if (squareCount == 0) {
				if (current == "(" && (prev == null || prev != "\\")) {
					parenCount++;
				} else if (current == ")" && (prev == null || prev != "\\")) {
					parenCount--;
					if (parenCount == 0) {
						return i;
						break;
					}
				}
			}
			prev = current;
		}
		return -1;
	}

	private function parsePatternDict(dict:Map<String, Any>):TmLanguagePattern {
		var result = new TmLanguagePattern();
		if (dict.exists("name")) {
			result.name = dict.get("name");
		}
		if (dict.exists("contentName")) {
			result.contentName = dict.get("contentName");
		}
		if (dict.exists("include")) {
			result.include = dict.get("include");
		}
		if (dict.exists("match")) {
			var match = dict.get("match");
			if ((match is String)) {
				var matchString:String = cast match;
				if (matchString.length > 0) {
					result.match = parseRegularExpression(matchString);
					result.matchLookbehindPositive = parseLookbehindPositive(matchString);
					result.matchLookbehindNegative = parseLookbehindNegative(matchString);
				}
			} else {
				throw "Unknown match: " + match;
			}
		}
		if (dict.exists("begin")) {
			var begin = dict.get("begin");
			if ((begin is String)) {
				var beginString:String = cast begin;
				if (beginString.length > 0) {
					result.begin = parseRegularExpression(beginString);
					result.beginLookbehindPositive = parseLookbehindPositive(beginString);
					result.beginLookbehindNegative = parseLookbehindNegative(beginString);
				}
			} else {
				throw "Unknown begin: " + begin;
			}
		}
		if (dict.exists("end")) {
			var end = dict.get("end");
			if ((end is String)) {
				var endString:String = cast end;
				if (endString.length > 0) {
					result.end = parseRegularExpression(endString);
					result.endLookbehindPositive = parseLookbehindPositive(endString);
					result.endLookbehindNegative = parseLookbehindNegative(endString);
				}
			} else {
				throw "Unknown end: " + end;
			}
		}
		if (dict.exists("captures")) {
			var rawCaptures:IMap<String, Any> = cast(dict.get("captures") : IMap<String, Any>);
			if (!(rawCaptures is IMap)) {
				throw "Invalid captures";
			}
			var captures:Map<String, TmLanguagePatternCapture> = [];
			for (key => value in rawCaptures) {
				if (Std.parseInt(key) == null) {
					// non-integer capture keys not supported
					continue;
				}
				if (!(value is IMap)) {
					throw "Invalid capture: " + Std.string(value);
				}
				var map:IMap<String, Any> = cast value;
				var name:String = null;
				if (map.exists("name")) {
					name = map.get("name");
				}
				var capture = new TmLanguagePatternCapture(name);
				if (map.exists("patterns")) {
					var capturePatterns:Array<Any> = Std.downcast(map.get("patterns"), Array);
					if (capturePatterns == null) {
						throw "Invalid patterns";
					}
					capture.patterns = capturePatterns.map(item -> parsePatternDict(item));
				}
				captures.set(key, capture);
			}
			result.captures = captures;
		}
		if (dict.exists("beginCaptures")) {
			var rawBeginCaptures:IMap<String, Any> = cast(dict.get("beginCaptures") : IMap<String, Any>);
			if (!(rawBeginCaptures is IMap)) {
				throw "Invalid beginCaptures";
			}
			var beginCaptures:Map<String, TmLanguagePatternCapture> = [];
			for (key => value in rawBeginCaptures) {
				if (Std.parseInt(key) == null) {
					// non-integer capture keys not supported
					continue;
				}
				if (!(value is IMap)) {
					throw "Invalid capture: " + Std.string(value);
				}
				var map:IMap<String, Any> = cast value;
				var name:String = null;
				if (map.exists("name")) {
					name = map.get("name");
				}
				var capture = new TmLanguagePatternCapture(name);
				if (map.exists("patterns")) {
					var capturePatterns:Array<Any> = Std.downcast(map.get("patterns"), Array);
					if (capturePatterns == null) {
						throw "Invalid patterns";
					}
					capture.patterns = capturePatterns.map(item -> parsePatternDict(item));
				}
				beginCaptures.set(key, capture);
			}
			result.beginCaptures = beginCaptures;
		}
		if (dict.exists("endCaptures")) {
			var rawEndCaptures:IMap<String, Any> = cast(dict.get("endCaptures") : IMap<String, Any>);
			if (!(rawEndCaptures is IMap)) {
				throw "Invalid endCaptures";
			}
			var endCaptures:Map<String, TmLanguagePatternCapture> = [];
			for (key => value in rawEndCaptures) {
				if (Std.parseInt(key) == null) {
					// non-integer capture keys not supported
					continue;
				}
				if (!(value is IMap)) {
					throw "Invalid capture: " + Std.string(value);
				}
				var map:IMap<String, Any> = cast value;
				var name:String = null;
				if (map.exists("name")) {
					name = map.get("name");
				}
				var capture = new TmLanguagePatternCapture(name);
				if (map.exists("patterns")) {
					var capturePatterns:Array<Any> = Std.downcast(map.get("patterns"), Array);
					if (capturePatterns == null) {
						throw "Invalid patterns";
					}
					capture.patterns = capturePatterns.map(item -> parsePatternDict(item));
				}
				endCaptures.set(key, capture);
			}
			result.endCaptures = endCaptures;
		}
		if (dict.exists("patterns")) {
			var patterns:Array<Any> = Std.downcast(dict.get("patterns"), Array);
			if (patterns == null) {
				throw "Invalid patterns";
			}
			result.patterns = patterns.map(item -> parsePatternDict(item));
		}

		if (dict.exists("repository")) {
			var repository:IMap<String, Any> = cast(dict.get("repository") : Map<String, Any>);
			if (!(repository is IMap)) {
				throw "Invalid repository";
			}
			var repositoryPatterns:Map<String, TmLanguagePattern> = [];
			for (key => value in repository) {
				if (!(value is IMap)) {
					throw 'Invalid respostory value for key "${key}"';
				}
				var pattern = parsePatternDict(value);
				pattern.repositoryKey = key;
				repositoryPatterns.set(key, pattern);
			}
			result.repository = repositoryPatterns;
		}
		return result;
	}

	private function parsePlistValueElement(element:Xml):Any {
		switch (element.nodeName) {
			case "string":
				return element.firstChild().nodeValue;
			case "real":
				var floatString = element.firstChild().nodeValue;
				var parsedFloat = Std.parseFloat(floatString);
				if (Math.isNaN(parsedFloat)) {
					throw "Invalid float: " + floatString;
				}
				return parsedFloat;
			case "integer":
				var integerString = element.firstChild().nodeValue;
				var parsedInteger = Std.parseInt(integerString);
				if (parsedInteger == null) {
					throw "Invalid integer: " + integerString;
				}
				return parsedInteger;
			case "true":
				return true;
			case "false":
				return false;
			case "array":
				return parsePlistArrayElement(element);
			case "dict":
				return parsePlistDictElement(element);
			case "date", "data":
				throw 'Unsupported element "${element.nodeName}".';
			default:
				throw 'Unknown element "${element.nodeName}".';
		}
	}

	private function parsePlistArrayElement(element:Xml):Array<Any> {
		var result:Array<Any> = [];
		for (child in element.elements()) {
			var current = parsePlistValueElement(child);
			result.push(current);
		}
		return result;
	}

	private function parsePlistDictElement(element:Xml):Map<String, Any> {
		var result:Map<String, Any> = [];
		var currentKey:String = null;
		for (child in element.elements()) {
			if (currentKey == null) {
				if (child.nodeName != "key") {
					throw 'Invalid element. Expected "key". Got "${child.nodeName}".';
				}
				currentKey = child.firstChild().nodeValue;
				continue;
			}
			var currentValue = parsePlistValueElement(child);
			if (currentValue == null) {
				// this shouldn't happen
				throw 'Error parsing element "${child.nodeName}".';
			}
			result.set(currentKey, currentValue);
			currentKey = null;
		}
		return result;
	}
}
