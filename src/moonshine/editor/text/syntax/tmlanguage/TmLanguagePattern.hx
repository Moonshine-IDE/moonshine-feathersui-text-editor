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
	A pattern defined in a TextMate grammar.
**/
class TmLanguagePattern {
	public var repositoryKey:String;
	public var name:String;
	public var match:EReg;
	public var matchLookbehindPositive:EReg;
	public var matchLookbehindNegative:EReg;
	public var begin:EReg;
	public var beginLookbehindPositive:EReg;
	public var beginLookbehindNegative:EReg;
	public var end:EReg;
	public var endLookbehindPositive:EReg;
	public var endLookbehindNegative:EReg;
	public var contentName:String;
	public var captures:Map<String, TmLanguagePatternCapture>;
	public var beginCaptures:Map<String, TmLanguagePatternCapture>;
	public var endCaptures:Map<String, TmLanguagePatternCapture>;
	public var patterns:Array<TmLanguagePattern>;
	public var repository:Map<String, TmLanguagePattern>;
	public var include:String;

	public function new(name:String = null) {
		if (name != null) {
			this.name = name;
		}
	}
}
