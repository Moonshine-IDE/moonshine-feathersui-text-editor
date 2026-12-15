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
	Uses a TextMate grammar to tokenize a string.
**/
class TmLanguageTokenizer {
	/**
		Capture patterns may match text that has captures with patterns of
		their own. Limits how deeply that may nest, in case a grammar's capture
		patterns would match the same text forever.
	**/
	private static final MAX_CAPTURE_DEPTH = 16;

	private var tmLanguage:TmLanguage;
	private var languagesByScopeName:Map<String, TmLanguage> = [];
	private var resolvedIncludes:Map<TmLanguagePattern, Array<TmLanguagePattern>> = [];
	private var flattenedPatterns:Map<Array<TmLanguagePattern>, Array<TmLanguagePattern>> = [];
	private var scopeStackStorage:Map<Int, TmScopeStack> = [];

	/**
		Creates a tokenizer for the specified grammar. Grammars for embedded
		languages may be passed as `embeddedLanguages`, and they will be used to
		resolve includes that reference another grammar by its scope name, such
		as `"include": "source.css"` or `"include": "source.css#property-names"`.
	**/
	public function new(tmLanguage:TmLanguage, ?embeddedLanguages:Array<TmLanguage>) {
		this.tmLanguage = tmLanguage;
		var languages = [tmLanguage];
		if (embeddedLanguages != null) {
			for (embeddedLanguage in embeddedLanguages) {
				if (embeddedLanguage != null && languages.indexOf(embeddedLanguage) == -1) {
					languages.push(embeddedLanguage);
				}
			}
		}
		for (language in languages) {
			if (language.scopeName != null && !languagesByScopeName.exists(language.scopeName)) {
				languagesByScopeName.set(language.scopeName, language);
			}
		}
		var visited:Array<TmLanguagePattern> = [];
		for (language in languages) {
			resolveIncludesInPatterns(language.patterns, language, visited);
			if (language.repository != null) {
				for (pattern in language.repository) {
					resolveIncludesInPatterns([pattern], language, visited);
				}
			}
		}
	}

	public function tokenize(text:String):Array<TmLanguageToken> {
		var newLine = ~/\r?\n/;
		var line:String = null;
		var lineStart = -1;
		var lineEnd = 0;
		var lineIndex = -1;
		function populateNextLine():Void {
			lineStart = lineEnd;
			line = null;
			lineIndex++;
			if (newLine.matchSub(text, lineStart)) {
				var matchedPos = newLine.matchedPos();
				lineEnd = matchedPos.pos + matchedPos.len;
			} else {
				// last line
				lineEnd = text.length;
			}
			if (lineStart == lineEnd) {
				line = null;
				return;
			}
			line = text.substring(lineStart, lineEnd);
		}
		populateNextLine();
		var tokens:Array<TmLanguageToken> = [];
		while (line != null) {
			var scopeStack:TmScopeStack = scopeStackStorage.get(lineIndex);
			if (scopeStack == null) {
				scopeStack = new TmScopeStack();
				scopeStackStorage.set(lineIndex, scopeStack);
			} else {
				// don't modify the original value because it may need to be saved
				// to generate ranges for this line again!
				scopeStack = scopeStack.clone();
			}
			var lineResult = tokenizeLine(line, scopeStack);
			scopeStackStorage.set(lineIndex + 1, lineResult.stack);
			for (token in lineResult.tokens) {
				token.start += lineStart;
				token.end += lineStart;
				tokens.push(token);
			}
			populateNextLine();
		}
		return tokens;
	}

	public function tokenizeLine(line:String, prevState:TmScopeStack):ITmTokenizedLineResult {
		var scopeStack = prevState;
		if (scopeStack.patternsStack.length == 0) {
			scopeStack.patternsStack.push(tmLanguage.patterns);
		}
		// ranges may overlap. the final result will be flattened into
		// non-overlapping ranges with multiple scopes after the entire line has
		// been processed.
		var ranges:Array<TmScopeForRange> = [];
		tokenizeRanges(line, 0, scopeStack, ranges, 0);
		var tokens = flattenRanges(ranges, 0, line.length, tmLanguage.scopeName);
		return new TmTokenizedLineResult(tokens, scopeStack);
	}

	/**
		Adds the ranges for the line, starting at the specified column, using
		the patterns and pending begin/end patterns in the scope stack.
	**/
	private function tokenizeRanges(line:String, startColumn:Int, scopeStack:TmScopeStack, ranges:Array<TmScopeForRange>, captureDepth:Int):Void {
		var columnIndex = startColumn;
		var patternsStack = scopeStack.patternsStack;
		var pendingEndPatternStack = scopeStack.pendingEndPatternStack;
		// the column where each pending begin/end pattern began on this line,
		// or -1 if it began on a previous line. used to detect endless loops
		// caused by zero-width begin/end matches that don't advance.
		var beginColumnStack:Array<Int> = pendingEndPatternStack.map(_ -> -1);
		var pendingScopeStack = scopeStack.pendingScopeStack;
		while (true) {
			var bestPattern:TmLanguagePattern = null;
			var bestPatternStartIndex:Int = 0x7FFFFFFF;
			var bestPatternEndIndex:Int = 0x7FFFFFFF;

			// find the pattern that matches at the lowest column index. if
			// multiple patterns match at the same index, the first one wins,
			// with included patterns taking the place of their include.
			var patterns = patternsStack[patternsStack.length - 1];
			for (pattern in flattenPatterns(patterns)) {
				var begin = pattern.begin;
				var match = pattern.match;
				// begin/end and match can't be combined
				if (begin != null) {
					var beginLookbehindPositive = pattern.beginLookbehindPositive;
					var beginLookbehindNegative = pattern.beginLookbehindNegative;
					var beginMatched = false;
					if (beginLookbehindPositive != null) {
						beginMatched = beginLookbehindPositive.match(line.substring(0, columnIndex)) && begin.matchSub(line, columnIndex);
					} else if (beginLookbehindNegative != null) {
						beginMatched = !beginLookbehindNegative.match(line.substring(0, columnIndex)) && begin.matchSub(line, columnIndex);
					} else {
						beginMatched = begin.matchSub(line, columnIndex);
					}
					if (beginMatched) {
						var beginPos = begin.matchedPos();
						if (bestPattern == null || beginPos.pos < bestPatternStartIndex) {
							bestPattern = pattern;
							bestPatternStartIndex = beginPos.pos;
							bestPatternEndIndex = beginPos.pos + beginPos.len;
						}
					}
				} else if (match != null) {
					var matchLookbehindPositive = pattern.matchLookbehindPositive;
					var matchLookbehindNegative = pattern.matchLookbehindNegative;
					var matched = false;
					if (matchLookbehindPositive != null) {
						matched = matchLookbehindPositive.match(line.substring(0, columnIndex)) && match.matchSub(line, columnIndex);
					} else if (matchLookbehindNegative != null) {
						matched = !matchLookbehindNegative.match(line.substring(0, columnIndex)) && match.matchSub(line, columnIndex);
					} else {
						matched = match.matchSub(line, columnIndex);
					}
					if (matched) {
						var matchedPos = match.matchedPos();
						if (bestPattern == null || matchedPos.pos < bestPatternStartIndex) {
							bestPattern = pattern;
							bestPatternStartIndex = matchedPos.pos;
							bestPatternEndIndex = matchedPos.pos + matchedPos.len;
						}
					}
				}
			}
			// if there's a pending end pattern, it wins when it matches at
			// the same column as the best pattern, or before it.
			var pendingEndPattern = pendingEndPatternStack.length > 0 ? pendingEndPatternStack[pendingEndPatternStack.length - 1] : null;
			// we go to the next line only when there's no best pattern, and
			// there's no match for the pending end pattern
			var nextLine = bestPattern == null && pendingEndPattern == null;
			if (pendingEndPattern != null) {
				var end = pendingEndPattern.end;
				var endLookbehindPositive = pendingEndPattern.endLookbehindPositive;
				var endLookbehindNegative = pendingEndPattern.endLookbehindNegative;
				var endMatched = false;
				if (endLookbehindPositive != null) {
					endMatched = endLookbehindPositive.match(line.substring(0, columnIndex)) && end.matchSub(line, columnIndex);
				} else if (endLookbehindNegative != null) {
					endMatched = !endLookbehindNegative.match(line.substring(0, columnIndex)) && end.matchSub(line, columnIndex);
				} else {
					endMatched = end.matchSub(line, columnIndex);
				}
				if (endMatched) {
					var endPos = end.matchedPos();

					// end takes precedence over sub-patterns
					if (bestPattern == null || (endPos.pos <= bestPatternStartIndex)) {
						var endEndIndex = endPos.pos + endPos.len;
						if (endEndIndex == columnIndex && beginColumnStack[beginColumnStack.length - 1] == columnIndex) {
							// the pattern was pushed and would be popped without
							// advancing, which would loop forever. stay in the
							// pattern for the rest of the line instead.
							pushPendingScopes(columnIndex, line.length, scopeStack, ranges);
							break;
						}
						bestPattern = null;
						bestPatternStartIndex = 0x7FFFFFFF;
						bestPatternEndIndex = 0x7FFFFFFF;
						pushPendingScopes(columnIndex, endPos.pos + endPos.len, scopeStack, ranges);
						columnIndex = endPos.pos + endPos.len;
						pushCaptureRanges(pendingEndPattern.endCaptures, end, endPos.pos, endPos.len, line, ranges, captureDepth);
						pendingEndPatternStack.pop();
						beginColumnStack.pop();
						pendingScopeStack.pop();
						patternsStack.pop();
						nextLine = false;
					} else {
						nextLine = bestPattern == null;
					}
				} else {
					nextLine = bestPattern == null;
				}
			}
			if (bestPattern != null) {
				var begin = bestPattern.begin;
				var end = bestPattern.end;
				var match = bestPattern.match;
				if (begin != null) {
					var beginPos = begin.matchedPos();
					if (beginPos.len == 0
						&& beginPos.pos == columnIndex
						&& pendingEndPattern == bestPattern
						&& beginColumnStack[beginColumnStack.length - 1] == columnIndex) {
						// the same pattern would be pushed again without
						// advancing, which would loop forever. stay in the
						// current pattern for the rest of the line instead.
						pushPendingScopes(columnIndex, line.length, scopeStack, ranges);
						break;
					}
					pushPendingScopes(columnIndex, beginPos.pos, scopeStack, ranges);
					columnIndex = beginPos.pos + beginPos.len;
					patternsStack.push(bestPattern.patterns);
					pendingEndPatternStack.push(bestPattern);
					beginColumnStack.push(beginPos.pos);
					pendingScopeStack.push(bestPattern.name);
					pushPendingScopes(beginPos.pos, columnIndex, scopeStack, ranges);
					pushCaptureRanges(bestPattern.beginCaptures, begin, beginPos.pos, beginPos.len, line, ranges, captureDepth);
				} else if (match != null) {
					pushPendingScopes(columnIndex, bestPatternEndIndex, scopeStack, ranges);
					pushRange(bestPattern.name, bestPatternStartIndex, bestPatternEndIndex, ranges);
					pushCaptureRanges(bestPattern.captures, match, bestPatternStartIndex, bestPatternEndIndex - bestPatternStartIndex, line, ranges,
						captureDepth);
					columnIndex = bestPatternEndIndex;
				}
			}
			if (nextLine) {
				pushPendingScopes(columnIndex, line.length, scopeStack, ranges);
				break;
			}
		}
	}

	/**
		Adds the ranges for the captures of the most recent match of the
		regular expression. If a capture has patterns, the captured text is
		tokenized with them too.
	**/
	private function pushCaptureRanges(captures:Map<String, TmLanguagePatternCapture>, regex:EReg, matchStart:Int, matchLength:Int, line:String,
			ranges:Array<TmScopeForRange>, captureDepth:Int):Void {
		if (captures == null) {
			return;
		}
		var matchText = line.substr(matchStart, matchLength);
		// read every captured string before tokenizing any capture patterns
		// because the patterns may reuse this regular expression
		var captureRanges:Array<{capture:TmLanguagePatternCapture, start:Int, end:Int}> = [];
		for (subMatchIndex in sortedCaptureIndices(captures)) {
			var matched:String = null;
			try {
				matched = regex.matched(subMatchIndex);
			} catch (e:Dynamic) {
				// some targets throw instead of returning null when a group
				// didn't participate in the match (such as one side of |)
			}
			if (matched == null) {
				continue;
			}
			var start = matchStart + matchText.indexOf(matched);
			captureRanges.push({
				capture: captures.get(Std.string(subMatchIndex)),
				start: start,
				end: start + matched.length
			});
		}
		for (captureRange in captureRanges) {
			var capture = captureRange.capture;
			pushRange(capture.name, captureRange.start, captureRange.end, ranges);
			if (capture.patterns == null
				|| capture.patterns.length == 0
				|| captureRange.end <= captureRange.start
				|| captureDepth >= MAX_CAPTURE_DEPTH) {
				continue;
			}
			// the text before the capture is kept for lookbehinds, but the
			// text after the capture is excluded so that matches can't extend
			// beyond the capture
			var captureStack = new TmScopeStack();
			captureStack.patternsStack.push(capture.patterns);
			tokenizeRanges(line.substring(0, captureRange.end), captureRange.start, captureStack, ranges, captureDepth + 1);
		}
	}

	/**
		Returns the begin/end and match patterns that may be used in place of
		the specified patterns, in order. Patterns that only contain other
		patterns, or that include them, are replaced by those patterns.
	**/
	private function flattenPatterns(patterns:Array<TmLanguagePattern>):Array<TmLanguagePattern> {
		if (patterns == null) {
			return [];
		}
		var result = flattenedPatterns.get(patterns);
		if (result == null) {
			result = [];
			// includes may be recursive, so each list of patterns is added
			// only once
			flattenPatternsInto(patterns, result, [patterns]);
			flattenedPatterns.set(patterns, result);
		}
		return result;
	}

	private function flattenPatternsInto(patterns:Array<TmLanguagePattern>, result:Array<TmLanguagePattern>, visited:Array<Array<TmLanguagePattern>>):Void {
		for (pattern in patterns) {
			if (pattern.begin != null || pattern.match != null) {
				result.push(pattern);
				continue;
			}
			var more = pattern.patterns;
			if (more == null || more.length == 0) {
				more = resolvedIncludes.get(pattern);
			}
			if (more == null || visited.indexOf(more) != -1) {
				continue;
			}
			visited.push(more);
			flattenPatternsInto(more, result, visited);
		}
	}

	private function pushPendingScopes(fromColumn:Int, toColumn:Int, scopeStack:TmScopeStack, ranges:Array<TmScopeForRange>):Void {
		for (pendingScope in scopeStack.pendingScopeStack) {
			pushRange(pendingScope, fromColumn, toColumn, ranges);
		}
	}

	private function pushRange(scopeName:String, start:Int, end:Int, ranges:Array<TmScopeForRange>):Void {
		if (scopeName == null || end <= start) {
			return;
		}
		ranges.push(new TmScopeForRange(scopeName, start, end));
	}

	private function sortedCaptureIndices(captures:Map<String, TmLanguagePatternCapture>):Array<Int> {
		var result:Array<Int> = [];
		for (key in captures.keys()) {
			var index = Std.parseInt(key);
			if (index != null) {
				result.push(index);
			}
		}
		result.sort((a, b) -> a - b);
		return result;
	}

	private function flattenRanges(ranges:Array<TmScopeForRange>, lineStart:Int, lineEnd:Int, rootScope:String):Array<TmLanguageToken> {
		var result:Array<TmLanguageToken> = [];
		if (lineEnd <= lineStart) {
			return result;
		}
		var boundaries:Array<Int> = [lineStart, lineEnd];
		for (range in ranges) {
			boundaries.push(range.start);
			boundaries.push(range.end);
		}
		boundaries.sort((a, b) -> a - b);
		var previous:TmLanguageToken = null;
		var segmentStart = boundaries[0];
		for (i in 1...boundaries.length) {
			var segmentEnd = boundaries[i];
			if (segmentEnd == segmentStart) {
				continue;
			}
			var scopes:Array<String> = rootScope != null ? [rootScope] : [];
			for (range in ranges) {
				if (range.start <= segmentStart && segmentEnd <= range.end) {
					scopes.push(range.scope);
				}
			}
			if (previous != null && previous.end == segmentStart && sameScopes(previous.scopes, scopes)) {
				// same scopes as the previous range, so extend it
				previous.end = segmentEnd;
			} else if (scopes.length > 0) {
				previous = new TmLanguageToken(scopes, segmentStart, segmentEnd);
				result.push(previous);
			} else {
				previous = null;
			}
			segmentStart = segmentEnd;
		}
		return result;
	}

	private function sameScopes(a:Array<String>, b:Array<String>):Bool {
		if (a.length != b.length) {
			return false;
		}
		for (i in 0...a.length) {
			if (a[i] != b[i]) {
				return false;
			}
		}
		return true;
	}

	private function resolveIncludesInPatterns(patterns:Array<TmLanguagePattern>, owner:TmLanguage, visited:Array<TmLanguagePattern>):Void {
		if (patterns == null) {
			return;
		}
		for (pattern in patterns) {
			if (pattern == null || visited.indexOf(pattern) != -1) {
				continue;
			}
			visited.push(pattern);
			if (isUnresolvedInclude(pattern)) {
				var resolved = resolveInclude(pattern.include, owner);
				if (resolved != null) {
					resolvedIncludes.set(pattern, resolved);
				}
			} else {
				resolveIncludesInPatterns(pattern.patterns, owner, visited);
			}
			resolveIncludesInCaptures(pattern.captures, owner, visited);
			resolveIncludesInCaptures(pattern.beginCaptures, owner, visited);
			resolveIncludesInCaptures(pattern.endCaptures, owner, visited);
		}
	}

	private function resolveIncludesInCaptures(captures:Map<String, TmLanguagePatternCapture>, owner:TmLanguage, visited:Array<TmLanguagePattern>):Void {
		if (captures == null) {
			return;
		}
		for (capture in captures) {
			resolveIncludesInPatterns(capture.patterns, owner, visited);
		}
	}

	private function isUnresolvedInclude(pattern:TmLanguagePattern):Bool {
		return pattern.include != null
			&& pattern.begin == null
			&& pattern.match == null
			&& (pattern.patterns == null || pattern.patterns.length == 0);
	}

	private function resolveInclude(include:String, owner:TmLanguage):Array<TmLanguagePattern> {
		if (include == "$self") {
			return owner.patterns;
		}
		if (include == "$base") {
			return tmLanguage.patterns;
		}
		var scopeName = include;
		var repositoryKey:String = null;
		var hashIndex = include.indexOf("#");
		if (hashIndex != -1) {
			scopeName = include.substr(0, hashIndex);
			repositoryKey = include.substr(hashIndex + 1);
		}
		// an empty scope name (like "#key") refers to the owner's repository
		var language = scopeName.length > 0 ? languagesByScopeName.get(scopeName) : owner;
		if (language == null) {
			return null;
		}
		if (repositoryKey == null) {
			return language.patterns;
		}
		if (language.repository == null) {
			return null;
		}
		var pattern = language.repository.get(repositoryKey);
		return pattern != null ? [pattern] : null;
	}
}

/**
	A scope applied to a specified range.
**/
private class TmScopeForRange {
	public var scope:String;
	public var start:Int;
	public var end:Int;

	public function new(scope:String, start:Int, end:Int) {
		this.scope = scope;
		this.start = start;
		this.end = end;
	}
}

private class TmTokenizedLineResult implements ITmTokenizedLineResult {
	public var tokens(default, null):Array<TmLanguageToken>;
	public var stack(default, null):TmScopeStack;

	public function new(tokens:Array<TmLanguageToken>, stack:TmScopeStack) {
		this.tokens = tokens;
		this.stack = stack;
	}
}
