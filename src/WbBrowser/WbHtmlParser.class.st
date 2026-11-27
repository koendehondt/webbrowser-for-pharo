"
I am a small, forgiving HTML parser. I turn HTML source into a tree of WbElement and WbText nodes rooted in a WbDocument.

I am not an HTML5 tree builder: I only know about void elements, raw text elements (script, style, ...), the most common implied end tags (p, li, td, ...) and character references. Malformed markup never raises an error.

	WbHtmlParser parse: '<p>Hello <b>world</b>'
"
Class {
	#name : 'WbHtmlParser',
	#superclass : 'Object',
	#instVars : [
		'stream',
		'document',
		'stack'
	],
	#classVars : [
		'NamedEntities'
	],
	#category : 'WbBrowser-Parser',
	#package : 'WbBrowser',
	#tag : 'Parser'
}

{ #category : 'entities' }
WbHtmlParser class >> codePointForEntity: aName [

	aName ifEmpty: [ ^ nil ].
	aName first = $# ifFalse: [ ^ self namedEntities at: aName ifAbsent: [ nil ] ].
	aName size < 2 ifTrue: [ ^ nil ].
	^ [
		aName second asLowercase = $x
			ifTrue: [ Integer readFrom: (aName allButFirst: 2) asUppercase base: 16 ]
			ifFalse: [ aName allButFirst asInteger ] ]
		on: Error
		do: [ nil ]
]

{ #category : 'entities' }
WbHtmlParser class >> decodeEntities: aString [
	"Replace the character references in aString (&amp; &#38; &#x26;) by the characters they denote. Unknown references are left untouched."

	| in |
	(aString includes: $&) ifFalse: [ ^ aString ].
	in := ReadStream on: aString.
	^ String streamContents: [ :out |
		[ in atEnd ] whileFalse: [
			| char |
			char := in next.
			char = $&
				ifTrue: [ self decodeEntityFrom: in on: out ]
				ifFalse: [ out nextPut: char ] ] ]
]

{ #category : 'entities' }
WbHtmlParser class >> decodeEntityFrom: in on: out [
	"The ampersand has been consumed. Either write the referenced character on out, or rewind and write the ampersand."

	| start name code |
	start := in position.
	name := String streamContents: [ :stream |
		[ in atEnd not and: [ stream position < 12 and: [ in peek isAlphaNumeric or: [ in peek = $# ] ] ] ] whileTrue: [ stream nextPut: in next ] ].
	in peekFor: $;.
	code := self codePointForEntity: name.
	(code isNil or: [ code < 1 or: [ code > 1114111 ] ]) ifTrue: [
		in position: start.
		^ out nextPut: $& ].
	out nextPut: (Character value: code)
]

{ #category : 'entities' }
WbHtmlParser class >> namedEntities [

	^ NamedEntities ifNil: [
		| pairs |
		pairs := #( 'amp' 38 'lt' 60 'gt' 62 'quot' 34 'apos' 39 'nbsp' 160 'copy' 169 'reg' 174 'trade' 8482 'mdash' 8212 'ndash' 8211 'hellip' 8230 'laquo' 171 'raquo' 187 'lsquo' 8216 'rsquo' 8217 'ldquo' 8220 'rdquo' 8221 'bull' 8226 'middot' 183 'euro' 8364 'pound' 163 'yen' 165 'cent' 162 'sect' 167 'para' 182 'deg' 176 'plusmn' 177 'times' 215 'divide' 247 'larr' 8592 'uarr' 8593 'rarr' 8594 'darr' 8595 'harr' 8596 'eacute' 233 'egrave' 232 'ecirc' 234 'euml' 235 'agrave' 224 'aacute' 225 'acirc' 226 'auml' 228 'ccedil' 231 'iuml' 239 'icirc' 238 'ocirc' 244 'ouml' 246 'ugrave' 249 'ucirc' 251 'uuml' 252 'szlig' 223 'ntilde' 241 'minus' 8722 'thinsp' 8201 'ensp' 8194 'emsp' 8195 'shy' 173 'zwj' 8205 'zwnj' 8204 'check' 10003 'star' 9734 ).
		NamedEntities := Dictionary new.
		1 to: pairs size by: 2 do: [ :index | NamedEntities at: (pairs at: index) put: (pairs at: index + 1) ].
		NamedEntities ]
]

{ #category : 'constants' }
WbHtmlParser class >> paragraphClosingTags [

	^ #( 'address' 'article' 'aside' 'blockquote' 'center' 'details' 'div' 'dl' 'fieldset' 'figcaption' 'figure' 'footer' 'form' 'h1' 'h2' 'h3' 'h4' 'h5' 'h6' 'header' 'hr' 'main' 'nav' 'ol' 'p' 'pre' 'section' 'table' 'ul' )
]

{ #category : 'parsing' }
WbHtmlParser class >> parse: aString [

	^ self new parse: aString
]

{ #category : 'constants' }
WbHtmlParser class >> rawTextTags [

	^ #( 'script' 'style' 'textarea' 'title' )
]

{ #category : 'constants' }
WbHtmlParser class >> voidTags [

	^ #( 'area' 'base' 'br' 'col' 'embed' 'hr' 'img' 'input' 'link' 'meta' 'param' 'source' 'track' 'wbr' )
]

{ #category : 'private' }
WbHtmlParser >> addText: aString [

	aString ifEmpty: [ ^ self ].
	self current addChild: (WbText text: aString)
]

{ #category : 'private - tree' }
WbHtmlParser >> closeElementNamed: aTag [
	"Handle an end tag: close the nearest open element with that tag, and everything opened since. Stray end tags are ignored."

	| index |
	index := stack findLast: [ :each | each tag = aTag ].
	index > 1 ifTrue: [ stack removeLast: stack size - index + 1 ]
]

{ #category : 'private - tree' }
WbHtmlParser >> closeImpliedEndTagsFor: aTag [
	"Some end tags may be omitted in HTML; close the elements that the start tag aTag implicitly ends."

	(self class paragraphClosingTags includes: aTag) ifTrue: [
		self closeOpen: #( 'p' ) within: #( 'td' 'th' 'table' 'caption' 'button' 'object' ) ].
	aTag = 'li' ifTrue: [ ^ self closeOpen: #( 'li' ) within: #( 'ul' 'ol' 'menu' ) ].
	(#( 'dt' 'dd' ) includes: aTag) ifTrue: [ ^ self closeOpen: #( 'dt' 'dd' ) within: #( 'dl' ) ].
	aTag = 'tr' ifTrue: [ ^ self closeOpen: #( 'tr' ) within: #( 'table' ) ].
	(#( 'td' 'th' ) includes: aTag) ifTrue: [ ^ self closeOpen: #( 'td' 'th' ) within: #( 'tr' 'table' ) ].
	(#( 'thead' 'tbody' 'tfoot' ) includes: aTag) ifTrue: [ ^ self closeOpen: #( 'thead' 'tbody' 'tfoot' ) within: #( 'table' ) ].
	aTag = 'option' ifTrue: [ ^ self closeOpen: #( 'option' ) within: #( 'select' ) ]
]

{ #category : 'private - tree' }
WbHtmlParser >> closeOpen: tags within: boundaries [
	"Close the nearest open element whose tag is one of tags, unless one of the boundaries is met first."

	stack size to: 2 by: -1 do: [ :index |
		| tag |
		tag := (stack at: index) tag.
		(tags includes: tag) ifTrue: [ ^ stack removeLast: stack size - index + 1 ].
		(boundaries includes: tag) ifTrue: [ ^ self ] ]
]

{ #category : 'private' }
WbHtmlParser >> current [

	^ stack last
]

{ #category : 'private - parsing' }
WbHtmlParser >> isAtEndTag: aString [

	| position candidate |
	stream peek = $< ifFalse: [ ^ false ].
	position := stream position.
	candidate := stream next: (aString size min: stream size - position).
	stream position: position.
	^ candidate asLowercase = aString
]

{ #category : 'parsing' }
WbHtmlParser >> parse: aString [
	"Answer a WbDocument for the given HTML source."

	stream := ReadStream on: aString.
	document := WbDocument new.
	stack := OrderedCollection with: document.
	[ stream atEnd ] whileFalse: [
		stream peek = $<
			ifTrue: [ self parseMarkup ]
			ifFalse: [ self parseText ] ].
	^ document
]

{ #category : 'private - parsing' }
WbHtmlParser >> parseEndTag [

	| name |
	stream next.
	name := self readName.
	stream upTo: $>.
	self closeElementNamed: name
]

{ #category : 'private - parsing' }
WbHtmlParser >> parseMarkup [
	"The stream is positioned on a less-than sign."

	| next |
	stream next.
	stream atEnd ifTrue: [ ^ self addText: '<' ].
	next := stream peek.
	next = $! ifTrue: [ ^ self skipDeclaration ].
	next = $? ifTrue: [ ^ stream upTo: $> ].
	next = $/ ifTrue: [ ^ self parseEndTag ].
	next isLetter ifTrue: [ ^ self parseStartTag ].
	self addText: '<'
]

{ #category : 'private - parsing' }
WbHtmlParser >> parseStartTag [

	| element |
	element := WbElement new tag: self readName.
	self readAttributesInto: element.
	self closeImpliedEndTagsFor: element tag.
	self current addChild: element.
	(self class voidTags includes: element tag) ifTrue: [ ^ self ].
	(self class rawTextTags includes: element tag) ifTrue: [ ^ self readRawTextInto: element ].
	stack addLast: element
]

{ #category : 'private - parsing' }
WbHtmlParser >> parseText [

	| text |
	text := String streamContents: [ :out |
		[ stream atEnd or: [ stream peek = $< ] ] whileFalse: [ out nextPut: stream next ] ].
	self addText: (self class decodeEntities: text)
]

{ #category : 'private - parsing' }
WbHtmlParser >> readAttributeName [

	^ (String streamContents: [ :out |
		[ stream atEnd or: [ stream peek isSeparator or: [ '=>/' includes: stream peek ] ] ] whileFalse: [ out nextPut: stream next ] ]) asLowercase
]

{ #category : 'private - parsing' }
WbHtmlParser >> readAttributeValue [
	"Answer the value following an attribute name; the empty string when there is none."

	| quote |
	stream skipSeparators.
	(stream peekFor: $=) ifFalse: [ ^ String new ].
	stream skipSeparators.
	stream atEnd ifTrue: [ ^ String new ].
	quote := stream peek.
	(quote = $" or: [ quote = $' ]) ifTrue: [
		stream next.
		^ self class decodeEntities: (stream upTo: quote) ].
	^ self class decodeEntities: (String streamContents: [ :out |
		[ stream atEnd or: [ stream peek isSeparator or: [ stream peek = $> ] ] ] whileFalse: [ out nextPut: stream next ] ])
]

{ #category : 'private - parsing' }
WbHtmlParser >> readAttributesInto: anElement [
	"Read attributes up to and including the closing greater-than sign."

	[
	stream skipSeparators.
	stream atEnd ] whileFalse: [
		(stream peekFor: $>) ifTrue: [ ^ self ].
		(stream peekFor: $/) ifFalse: [
			| name |
			name := self readAttributeName.
			name
				ifEmpty: [ stream next ]
				ifNotEmpty: [ anElement attributeAt: name put: self readAttributeValue ] ] ]
]

{ #category : 'private - parsing' }
WbHtmlParser >> readName [

	^ (String streamContents: [ :out |
		[ stream atEnd not and: [ stream peek isAlphaNumeric or: [ '-_:' includes: stream peek ] ] ] whileTrue: [ out nextPut: stream next ] ]) asLowercase
]

{ #category : 'private - parsing' }
WbHtmlParser >> readRawTextInto: anElement [
	"Read the contents of a script, style, textarea or title element: everything up to its end tag is character data."

	| endTag text |
	endTag := '</' , anElement tag.
	text := String streamContents: [ :out |
		[ stream atEnd or: [ self isAtEndTag: endTag ] ] whileFalse: [ out nextPut: stream next ] ].
	stream upTo: $>.
	(#( 'title' 'textarea' ) includes: anElement tag) ifTrue: [ text := self class decodeEntities: text ].
	text ifNotEmpty: [ anElement addChild: (WbText text: text) ]
]

{ #category : 'private - parsing' }
WbHtmlParser >> skipDeclaration [
	"Skip a comment or a doctype."

	| start |
	stream next.
	start := stream position.
	((stream peekFor: $-) and: [ stream peekFor: $- ])
		ifTrue: [ stream upToAll: '-->' ]
		ifFalse: [
			stream position: start.
			stream upTo: $> ]
]
