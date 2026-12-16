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

/**
	Reader for TextMate grammars that accepts the JSON file format.
**/
class TmLanguageJsonReader implements ITmLanguageReader {
	private static final FLAGS_PATTERN = ~/\(\?([a-zA-Z]+)\)/;
	private static final WHITESPACE_PATTERN = ~/\s+/g;

	private var json:Any;

	public function new(json:Any) {
		this.json = json;
	}

	public function read():TmLanguage {
		if (!Reflect.isObject(json) || Type.typeof(json) != TObject) {
			throw 'Invalid JSON.';
		}
		var result = new TmLanguage();
		if (Reflect.hasField(json, "name")) {
			result.name = cast(Reflect.field(json, "name"), String);
		}
		if (Reflect.hasField(json, "scopeName")) {
			result.scopeName = cast(Reflect.field(json, "scopeName"), String);
		} else {
			throw 'Missing scopeName field.';
		}
		if (Reflect.hasField(json, "fileTypes")) {
			var fileTypes:Array<Dynamic> = Std.downcast(Reflect.field(json, "fileTypes"), Array);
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
		if (Reflect.hasField(json, "foldingStartMarker")) {
			var foldingStartMarkerText = cast(Reflect.field(json, "foldingStartMarker"), String);
			if (foldingStartMarkerText.length > 0) {
				result.foldingStartMarker = parseRegularExpression(foldingStartMarkerText);
			}
		}
		if (Reflect.hasField(json, "foldingStopMarker")) {
			var foldingStopMarkerText = cast(Reflect.field(json, "foldingStopMarker"), String);
			if (foldingStopMarkerText.length > 0) {
				result.foldingStopMarker = parseRegularExpression(foldingStopMarkerText);
			}
		}
		if (Reflect.hasField(json, "firstLineMatch")) {
			var firstLineMatchText = cast(Reflect.field(json, "firstLineMatch"), String);
			if (firstLineMatchText.length > 0) {
				result.firstLineMatch = parseRegularExpression(firstLineMatchText);
			}
		}
		if (Reflect.hasField(json, "repository")) {
			var repository:Any = Reflect.field(json, "repository");
			var repositoryPatterns:Map<String, TmLanguagePattern> = [];
			for (key in Reflect.fields(repository)) {
				var value:Any = Reflect.field(repository, key);
				var pattern = parsePatternObject(value);
				pattern.repositoryKey = key;
				repositoryPatterns.set(key, pattern);
			}
			result.repository = repositoryPatterns;
		}
		var rootScopes = result.repository != null ? [result.repository] : [];
		resolveIncludesInRepository(result.repository, rootScopes);
		if (Reflect.hasField(json, "patterns")) {
			var patterns:Array<Any> = Std.downcast(Reflect.field(json, "patterns"), Array);
			if (patterns == null) {
				throw "Invalid patterns";
			}
			result.patterns = patterns.map(item -> parsePatternObject(item));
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

	private function parsePatternObject(obj:Any):TmLanguagePattern {
		var result = new TmLanguagePattern();
		if (Reflect.hasField(obj, "name")) {
			result.name = Reflect.field(obj, "name");
		}
		if (Reflect.hasField(obj, "contentName")) {
			result.contentName = Reflect.field(obj, "contentName");
		}
		if (Reflect.hasField(obj, "include")) {
			result.include = Reflect.field(obj, "include");
		}
		if (Reflect.hasField(obj, "match")) {
			var match = Reflect.field(obj, "match");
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
		if (Reflect.hasField(obj, "begin")) {
			var begin = Reflect.field(obj, "begin");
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
		if (Reflect.hasField(obj, "end")) {
			var end = Reflect.field(obj, "end");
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
		if (Reflect.hasField(obj, "captures")) {
			var rawCaptures:Any = Reflect.field(obj, "captures");
			var captures:Map<String, TmLanguagePatternCapture> = [];
			for (key in Reflect.fields(rawCaptures)) {
				if (Std.parseInt(key) == null) {
					// non-integer capture keys not supported
					continue;
				}
				var value = Reflect.field(rawCaptures, key);
				var name:String = null;
				if (Reflect.hasField(value, "name")) {
					name = Reflect.field(value, "name");
				}
				var capture = new TmLanguagePatternCapture(name);
				if (Reflect.hasField(value, "patterns")) {
					var capturePatterns:Array<Any> = Std.downcast(Reflect.field(value, "patterns"), Array);
					if (capturePatterns == null) {
						throw "Invalid patterns";
					}
					capture.patterns = capturePatterns.map(item -> parsePatternObject(item));
				}
				captures.set(key, capture);
			}
			result.captures = captures;
		}
		if (Reflect.hasField(obj, "beginCaptures")) {
			var rawBeginCaptures:Any = Reflect.field(obj, "beginCaptures");
			var beginCaptures:Map<String, TmLanguagePatternCapture> = [];
			for (key in Reflect.fields(rawBeginCaptures)) {
				if (Std.parseInt(key) == null) {
					// non-integer capture keys not supported
					continue;
				}
				var value = Reflect.field(rawBeginCaptures, key);
				var name:String = null;
				if (Reflect.hasField(value, "name")) {
					name = Reflect.field(value, "name");
				}
				var capture = new TmLanguagePatternCapture(name);
				if (Reflect.hasField(value, "patterns")) {
					var capturePatterns:Array<Any> = Std.downcast(Reflect.field(value, "patterns"), Array);
					if (capturePatterns == null) {
						throw "Invalid patterns";
					}
					capture.patterns = capturePatterns.map(item -> parsePatternObject(item));
				}
				beginCaptures.set(key, capture);
			}
			result.beginCaptures = beginCaptures;
		}
		if (Reflect.hasField(obj, "endCaptures")) {
			var rawEndCaptures:Any = Reflect.field(obj, "endCaptures");
			var endCaptures:Map<String, TmLanguagePatternCapture> = [];
			for (key in Reflect.fields(rawEndCaptures)) {
				if (Std.parseInt(key) == null) {
					// non-integer capture keys not supported
					continue;
				}
				var value = Reflect.field(rawEndCaptures, key);
				var name:String = null;
				if (Reflect.hasField(value, "name")) {
					name = Reflect.field(value, "name");
				}
				var capture = new TmLanguagePatternCapture(name);
				if (Reflect.hasField(value, "patterns")) {
					var capturePatterns:Array<Any> = Std.downcast(Reflect.field(value, "patterns"), Array);
					if (capturePatterns == null) {
						throw "Invalid patterns";
					}
					capture.patterns = capturePatterns.map(item -> parsePatternObject(item));
				}
				endCaptures.set(key, capture);
			}
			result.endCaptures = endCaptures;
		}
		if (Reflect.hasField(obj, "patterns")) {
			var patterns:Array<Any> = Std.downcast(Reflect.field(obj, "patterns"), Array);
			if (patterns == null) {
				throw "Invalid patterns";
			}
			result.patterns = patterns.map(item -> parsePatternObject(item));
		}
		if (Reflect.hasField(obj, "repository")) {
			var repository:Any = Reflect.field(obj, "repository");
			var repositoryPatterns:Map<String, TmLanguagePattern> = [];
			for (key in Reflect.fields(repository)) {
				var value:Any = Reflect.field(repository, key);
				var pattern = parsePatternObject(value);
				pattern.repositoryKey = key;
				repositoryPatterns.set(key, pattern);
			}
			result.repository = repositoryPatterns;
		}
		return result;
	}
}
