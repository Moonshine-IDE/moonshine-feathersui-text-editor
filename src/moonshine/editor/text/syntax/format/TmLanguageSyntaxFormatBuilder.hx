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

package moonshine.editor.text.syntax.format;

import moonshine.editor.text.syntax.parser.TmLanguageLineParser;
import openfl.text.TextFormat;

/**
	Builds the set of text styles for the TextMate Grammars.
**/
class TmLanguageSyntaxFormatBuilder {
	private var _colorSettings:SyntaxColorSettings;
	private var _fontSettings:SyntaxFontSettings;

	/**
		Creates a new `TmLanguageSyntaxFormatBuilder` object.
	**/
	public function new() {}

	/**
		Specifies the `SyntaxColorSettings` to use when creating the
		`TextFormat` objects.
	**/
	public function setColorSettings(settings:SyntaxColorSettings):TmLanguageSyntaxFormatBuilder {
		_colorSettings = settings;
		return this;
	}

	/**
		Specifies the `SyntaxFontSettings` to use when creating the
		`TextFormat` objects.
	**/
	public function setFontSettings(settings:SyntaxFontSettings):TmLanguageSyntaxFormatBuilder {
		_fontSettings = settings;
		return this;
	}

	/**
		Creates a mapping of language text styles to `TextFormat` objects.
	**/
	public function build():Map<Int, TextFormat> {
		if (_colorSettings == null) {
			_colorSettings = new SyntaxColorSettings();
		}
		if (_fontSettings == null) {
			_fontSettings = new SyntaxFontSettings();
		}
		var formats:Map<Int, TextFormat> = [];
		formats.set(0 /* default, parser fault */, getTextFormat(_colorSettings.invalidColor));
		formats.set(TmLanguageLineParser.TM_DEFAULT, getTextFormat(_colorSettings.foregroundColor));

		formats.set(TmLanguageLineParser.TM_COMMENT, getTextFormat(_colorSettings.commentColor));
		formats.set(TmLanguageLineParser.TM_COMMENT__LINE, getTextFormat(_colorSettings.commentColor));
		formats.set(TmLanguageLineParser.TM_COMMENT__LINE__DOUBLE_DASH, getTextFormat(_colorSettings.commentColor));
		formats.set(TmLanguageLineParser.TM_COMMENT__LINE__DOUBLE_SLASH, getTextFormat(_colorSettings.commentColor));
		formats.set(TmLanguageLineParser.TM_COMMENT__LINE__NUMBER_SIGN, getTextFormat(_colorSettings.commentColor));
		formats.set(TmLanguageLineParser.TM_COMMENT__LINE__PERCENTAGE, getTextFormat(_colorSettings.commentColor));
		formats.set(TmLanguageLineParser.TM_COMMENT__BLOCK, getTextFormat(_colorSettings.commentColor));
		formats.set(TmLanguageLineParser.TM_COMMENT__BLOCK__DOCUMENTATION, getTextFormat(_colorSettings.commentColor));

		formats.set(TmLanguageLineParser.TM_CONSTANT, getTextFormat(_colorSettings.foregroundColor));
		formats.set(TmLanguageLineParser.TM_CONSTANT__NUMERIC, getTextFormat(_colorSettings.numberColor));
		formats.set(TmLanguageLineParser.TM_CONSTANT__CHARACTER, getTextFormat(_colorSettings.stringColor));
		formats.set(TmLanguageLineParser.TM_CONSTANT__CHARACTER__ESCAPE, getTextFormat(_colorSettings.stringColor));
		formats.set(TmLanguageLineParser.TM_CONSTANT__LANGUAGE, getTextFormat(_colorSettings.valueColor));
		formats.set(TmLanguageLineParser.TM_CONSTANT__OTHER, getTextFormat(_colorSettings.valueColor));

		formats.set(TmLanguageLineParser.TM_ENTITY, getTextFormat(_colorSettings.foregroundColor));
		formats.set(TmLanguageLineParser.TM_ENTITY__NAME, getTextFormat(_colorSettings.foregroundColor));
		formats.set(TmLanguageLineParser.TM_ENTITY__NAME__CLASS, getTextFormat(_colorSettings.typeNameColor));
		formats.set(TmLanguageLineParser.TM_ENTITY__NAME__FUNCTION, getTextFormat(_colorSettings.methodNameColor));
		formats.set(TmLanguageLineParser.TM_ENTITY__NAME__INTERFACE, getTextFormat(_colorSettings.typeNameColor));
		formats.set(TmLanguageLineParser.TM_ENTITY__NAME__LABEL, getTextFormat(_colorSettings.foregroundColor));
		formats.set(TmLanguageLineParser.TM_ENTITY__NAME__NAMESPACE, getTextFormat(_colorSettings.foregroundColor));
		formats.set(TmLanguageLineParser.TM_ENTITY__NAME__SCOPE_RESOULTION, getTextFormat(_colorSettings.foregroundColor));
		formats.set(TmLanguageLineParser.TM_ENTITY__NAME__SECTION, getTextFormat(_colorSettings.foregroundColor));
		formats.set(TmLanguageLineParser.TM_ENTITY__NAME__TAG, getTextFormat(_colorSettings.tagNameColor));
		formats.set(TmLanguageLineParser.TM_ENTITY__NAME__TYPE, getTextFormat(_colorSettings.typeNameColor));
		formats.set(TmLanguageLineParser.TM_ENTITY__OTHER, getTextFormat(_colorSettings.foregroundColor));
		formats.set(TmLanguageLineParser.TM_ENTITY__OTHER__ATTRIBUTE_NAME, getTextFormat(_colorSettings.tagAttributeNameColor));
		formats.set(TmLanguageLineParser.TM_ENTITY__OTHER__INHERITED_CLASS, getTextFormat(_colorSettings.typeNameColor));

		formats.set(TmLanguageLineParser.TM_INVALID, getTextFormat(_colorSettings.invalidColor));
		formats.set(TmLanguageLineParser.TM_INVALID__DEPRECATED, getTextFormat(_colorSettings.invalidColor));
		formats.set(TmLanguageLineParser.TM_INVALID__ILLEGAL, getTextFormat(_colorSettings.invalidColor));

		formats.set(TmLanguageLineParser.TM_KEYWORD, getTextFormat(_colorSettings.keywordColor));
		formats.set(TmLanguageLineParser.TM_KEYWORD__CONTROL, getTextFormat(_colorSettings.keywordColor));
		formats.set(TmLanguageLineParser.TM_KEYWORD__CONTROL__CONDITIONAL, getTextFormat(_colorSettings.keywordColor));
		formats.set(TmLanguageLineParser.TM_KEYWORD__CONTROL__IMPORT, getTextFormat(_colorSettings.keywordColor));
		formats.set(TmLanguageLineParser.TM_KEYWORD__OPERATOR, getTextFormat(_colorSettings.keywordColor));
		formats.set(TmLanguageLineParser.TM_KEYWORD__OPERATOR__ARITHMETIC, getTextFormat(_colorSettings.keywordColor));
		formats.set(TmLanguageLineParser.TM_KEYWORD__OPERATOR__ASSIGNMENT, getTextFormat(_colorSettings.keywordColor));
		formats.set(TmLanguageLineParser.TM_KEYWORD__OPERATOR__BITWISE, getTextFormat(_colorSettings.keywordColor));
		formats.set(TmLanguageLineParser.TM_KEYWORD__OPERATOR__LOGICAL, getTextFormat(_colorSettings.keywordColor));
		formats.set(TmLanguageLineParser.TM_KEYWORD__OPERATOR__WORD, getTextFormat(_colorSettings.keywordColor));
		formats.set(TmLanguageLineParser.TM_KEYWORD__OTHER, getTextFormat(_colorSettings.keywordColor));

		formats.set(TmLanguageLineParser.TM_MARKUP, getTextFormat(_colorSettings.foregroundColor));
		formats.set(TmLanguageLineParser.TM_MARKUP__BOLD, getTextFormat(_colorSettings.foregroundColor));
		formats.set(TmLanguageLineParser.TM_MARKUP__DELETED, getTextFormat(_colorSettings.foregroundColor));
		formats.set(TmLanguageLineParser.TM_MARKUP__HEADING, getTextFormat(_colorSettings.foregroundColor));
		formats.set(TmLanguageLineParser.TM_MARKUP__INSERTED, getTextFormat(_colorSettings.foregroundColor));
		formats.set(TmLanguageLineParser.TM_MARKUP__ITALIC, getTextFormat(_colorSettings.foregroundColor));
		formats.set(TmLanguageLineParser.TM_MARKUP__LIST, getTextFormat(_colorSettings.foregroundColor));
		formats.set(TmLanguageLineParser.TM_MARKUP__LIST__NUMBERED, getTextFormat(_colorSettings.foregroundColor));
		formats.set(TmLanguageLineParser.TM_MARKUP__LIST__UNNUMBERED, getTextFormat(_colorSettings.foregroundColor));
		formats.set(TmLanguageLineParser.TM_MARKUP__QUOTE, getTextFormat(_colorSettings.foregroundColor));
		formats.set(TmLanguageLineParser.TM_MARKUP__RAW, getTextFormat(_colorSettings.foregroundColor));
		formats.set(TmLanguageLineParser.TM_MARKUP__UNDERLINE, getTextFormat(_colorSettings.foregroundColor));
		formats.set(TmLanguageLineParser.TM_MARKUP__OTHER, getTextFormat(_colorSettings.foregroundColor));

		formats.set(TmLanguageLineParser.TM_META, getTextFormat(_colorSettings.foregroundColor));
		formats.set(TmLanguageLineParser.TM_META__TAG, getTextFormat(_colorSettings.tagNameColor));
		formats.set(TmLanguageLineParser.TM_META__PROPERTY_NAME, getTextFormat(_colorSettings.fieldNameColor));

		formats.set(TmLanguageLineParser.TM_PUNCTUATION, getTextFormat(_colorSettings.foregroundColor));
		formats.set(TmLanguageLineParser.TM_PUNCTUATION__DEFINITION, getTextFormat(_colorSettings.foregroundColor));
		formats.set(TmLanguageLineParser.TM_PUNCTUATION__DEFINITION__ANNOTATION, getTextFormat(_colorSettings.foregroundColor));
		formats.set(TmLanguageLineParser.TM_PUNCTUATION__DEFINITION__COMMENT, getTextFormat(_colorSettings.commentColor));
		formats.set(TmLanguageLineParser.TM_PUNCTUATION__DEFINITION__KEYWORD, getTextFormat(_colorSettings.foregroundColor));
		formats.set(TmLanguageLineParser.TM_PUNCTUATION__DEFINITION__STRING, getTextFormat(_colorSettings.foregroundColor));
		formats.set(TmLanguageLineParser.TM_PUNCTUATION__DEFINITION__VARIABLE, getTextFormat(_colorSettings.foregroundColor));
		formats.set(TmLanguageLineParser.TM_PUNCTUATION__SECTION, getTextFormat(_colorSettings.foregroundColor));
		formats.set(TmLanguageLineParser.TM_PUNCTUATION__SECTION__BLOCK, getTextFormat(_colorSettings.foregroundColor));
		formats.set(TmLanguageLineParser.TM_PUNCTUATION__SECTION__BRACES, getTextFormat(_colorSettings.foregroundColor));
		formats.set(TmLanguageLineParser.TM_PUNCTUATION__SECTION__BRACKETS, getTextFormat(_colorSettings.foregroundColor));
		formats.set(TmLanguageLineParser.TM_PUNCTUATION__SECTION__GROUP, getTextFormat(_colorSettings.foregroundColor));
		formats.set(TmLanguageLineParser.TM_PUNCTUATION__SECTION__INTERPOLATION, getTextFormat(_colorSettings.foregroundColor));
		formats.set(TmLanguageLineParser.TM_PUNCTUATION__SECTION__PARENS, getTextFormat(_colorSettings.foregroundColor));

		formats.set(TmLanguageLineParser.TM_STORAGE, getTextFormat(_colorSettings.keywordColor));
		formats.set(TmLanguageLineParser.TM_STORAGE__MODIFIER, getTextFormat(_colorSettings.keywordColor));
		formats.set(TmLanguageLineParser.TM_STORAGE__TYPE, getTextFormat(_colorSettings.typeKeywordColor));

		formats.set(TmLanguageLineParser.TM_STRING, getTextFormat(_colorSettings.stringColor));
		formats.set(TmLanguageLineParser.TM_STRING__QUOTED, getTextFormat(_colorSettings.stringColor));
		formats.set(TmLanguageLineParser.TM_STRING__QUOTED__SINGLE, getTextFormat(_colorSettings.stringColor));
		formats.set(TmLanguageLineParser.TM_STRING__QUOTED__DOUBLE, getTextFormat(_colorSettings.stringColor));
		formats.set(TmLanguageLineParser.TM_STRING__QUOTED__TRIPLE, getTextFormat(_colorSettings.stringColor));
		formats.set(TmLanguageLineParser.TM_STRING__QUOTED__OTHER, getTextFormat(_colorSettings.stringColor));
		formats.set(TmLanguageLineParser.TM_STRING__UNQUOTED, getTextFormat(_colorSettings.stringColor));
		formats.set(TmLanguageLineParser.TM_STRING__INTERPOLATED, getTextFormat(_colorSettings.stringColor));
		formats.set(TmLanguageLineParser.TM_STRING__REGEXP, getTextFormat(_colorSettings.stringColor));
		formats.set(TmLanguageLineParser.TM_STRING__OTHER, getTextFormat(_colorSettings.stringColor));

		formats.set(TmLanguageLineParser.TM_SUPPORT, getTextFormat(_colorSettings.foregroundColor));
		formats.set(TmLanguageLineParser.TM_SUPPORT__CLASS, getTextFormat(_colorSettings.typeKeywordColor));
		formats.set(TmLanguageLineParser.TM_SUPPORT__CONSTANT, getTextFormat(_colorSettings.valueColor));
		formats.set(TmLanguageLineParser.TM_SUPPORT__FUNCTION, getTextFormat(_colorSettings.methodNameColor));
		formats.set(TmLanguageLineParser.TM_SUPPORT__TYPE, getTextFormat(_colorSettings.typeKeywordColor));
		formats.set(TmLanguageLineParser.TM_SUPPORT__VARIABLE, getTextFormat(_colorSettings.fieldNameColor));
		formats.set(TmLanguageLineParser.TM_SUPPORT__OTHER, getTextFormat(_colorSettings.foregroundColor));

		formats.set(TmLanguageLineParser.TM_VARIABLE, getTextFormat(_colorSettings.foregroundColor));
		formats.set(TmLanguageLineParser.TM_VARIABLE__LANGUAGE, getTextFormat(_colorSettings.thisSelfKeywordColor));
		formats.set(TmLanguageLineParser.TM_VARIABLE__PARAMETER, getTextFormat(_colorSettings.parameterNameColor));
		formats.set(TmLanguageLineParser.TM_VARIABLE__OTHER, getTextFormat(_colorSettings.foregroundColor));

		return formats;
	}

	private function getTextFormat(fontColor:UInt):TextFormat {
		var format = new TextFormat(_fontSettings.fontFamily, _fontSettings.fontSize, fontColor);
		format.tabStops = _fontSettings.tabStops;
		return format;
	}
}
