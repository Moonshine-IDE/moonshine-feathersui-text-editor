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
	A range of text and the named scopes from a TextMate grammar that apply to
	it. Scopes are ordered from outermost to innermost.
**/
class TmLanguageToken {
	public var scopes:Array<String>;
	public var start:Int;
	public var end:Int;

	public function new(scopes:Array<String>, start:Int, end:Int) {
		this.scopes = scopes;
		this.start = start;
		this.end = end;
	}

	public function clone():TmLanguageToken {
		return new TmLanguageToken(scopes.copy(), start, end);
	}
}
