"
I parse CSS source into the WbCssRules of a WbStyleSheet.

	WbCssParser parse: 'p.note > a { color: red }'.
	WbCssParser new parse: moreSource into: aStyleSheet.
	WbCssParser declarationsFrom: 'color: red; margin: 0 auto'.

I am forgiving: what I do not understand is skipped. Rules inside @media are kept when the media query matches a screen of my viewport width; @supports and @layer blocks are always kept; other at-rules (@import, @font-face, @keyframes, ...) are ignored. A rule with a selector that cannot be parsed is dropped as a whole, as the specification demands.
"
Class {
	#name : 'WbCssParser',
	#superclass : 'Object',
	#instVars : [
		'sheet',
		'viewportWidth',
		'baseUrl'
	],
	#category : 'WbBrowser-CSS',
	#package : 'WbBrowser',
	#tag : 'CSS'
}

{ #category : 'parsing' }
WbCssParser class >> copyStringFrom: aStream quote: aCharacter on: out [
	"The opening quote has been read and written. Copy the rest of the string, closing quote included."

	[ aStream atEnd ] whileFalse: [
		| char |
		char := aStream next.
		out nextPut: char.
		char = aCharacter ifTrue: [ ^ self ].
		(char = $\ and: [ aStream atEnd not ]) ifTrue: [ out nextPut: aStream next ] ]
]

{ #category : 'parsing' }
WbCssParser class >> declarationFrom: aString [

	| colon property value important |
	colon := aString indexOf: $:.
	colon = 0 ifTrue: [ ^ nil ].
	property := (aString first: colon - 1) trimBoth.
	(property isEmpty or: [ property anySatisfy: [ :each | each isSeparator or: [ '{}&>' includes: each ] ] ]) ifTrue: [ ^ nil ].
	(property beginsWith: '--') ifFalse: [ property := property asLowercase ].
	value := (aString allButFirst: colon) trimBoth.
	important := value asLowercase endsWith: '!important'.
	important ifTrue: [ value := (value allButLast: 10) trimBoth ].
	value ifEmpty: [ ^ nil ].
	^ WbCssDeclaration property: property value: value important: important
]

{ #category : 'parsing' }
WbCssParser class >> declarationsFrom: aString [
	"Answer the WbCssDeclarations in the contents of a declaration block or of a style attribute."

	| declarations |
	declarations := OrderedCollection new.
	(self split: aString at: $;) do: [ :each |
		(self declarationFrom: each) ifNotNil: [ :declaration | declarations add: declaration ] ].
	^ declarations asArray
]

{ #category : 'parsing' }
WbCssParser class >> parse: aString [

	^ self new parse: aString
]

{ #category : 'parsing' }
WbCssParser class >> split: aString at: aCharacter [
	"Split aString on aCharacter, but not inside quotes, parentheses, brackets or braces. The parts are trimmed and the empty ones left out."

	| parts in depth part flush |
	parts := OrderedCollection new.
	in := ReadStream on: aString.
	depth := 0.
	part := WriteStream on: String new.
	flush := [
		part contents trimBoth ifNotEmpty: [ :text | parts add: text ].
		part := WriteStream on: String new ].
	[ in atEnd ] whileFalse: [
		| char |
		char := in next.
		(char = aCharacter and: [ depth = 0 ])
			ifTrue: [ flush value ]
			ifFalse: [
				part nextPut: char.
				('([{' includes: char) ifTrue: [ depth := depth + 1 ].
				(')]}' includes: char) ifTrue: [ depth := depth - 1 max: 0 ].
				(char = $" or: [ char = $' ]) ifTrue: [ self copyStringFrom: in quote: char on: part ] ] ].
	flush value.
	^ parts
]

{ #category : 'private' }
WbCssParser >> addRuleWithSelectors: aPrelude declarations: aBlock [

	| declarations selectors |
	declarations := self class declarationsFrom: aBlock.
	declarations ifEmpty: [ ^ self ].
	selectors := [ (self class split: aPrelude at: $,) collect: [ :each | WbCssSelector fromString: each ] ]
		on: Error
		do: [ ^ self ].
	selectors ifEmpty: [ ^ self ].
	sheet addRule: (WbCssRule selectors: selectors asArray declarations: declarations)
]

{ #category : 'private' }
WbCssParser >> atRule: aPrelude block: aBlock [

	| end name |
	end := aPrelude findFirst: [ :each | each isSeparator or: [ each = $( ] ].
	name := (end = 0
		ifTrue: [ aPrelude ]
		ifFalse: [ aPrelude first: end - 1 ]) asLowercase.
	name = '@media' ifTrue: [
		^ (self mediaMatches: (aPrelude allButFirst: name size)) ifTrue: [ self parseRules: aBlock ] ].
	name = '@font-face' ifTrue: [
		^ (WbFontFace declarations: (self class declarationsFrom: aBlock) baseUrl: baseUrl) ifNotNil: [ :face | sheet addFontFace: face ] ].
	(#( '@supports' '@layer' ) includes: name) ifTrue: [ self parseRules: aBlock ]
]

{ #category : 'accessing' }
WbCssParser >> baseUrl: aUrl [
	"Set the URL of the stylesheet being parsed, against which the URLs in it are resolved."

	baseUrl := aUrl
]

{ #category : 'initialization' }
WbCssParser >> initialize [

	super initialize.
	viewportWidth := 1000
]

{ #category : 'media queries' }
WbCssParser >> mediaFeatureMatches: aString [
	"A media type or a single feature in parentheses. Unknown features do not match."

	| name value length |
	(#( 'screen' 'all' ) includes: aString) ifTrue: [ ^ true ].
	(aString beginsWith: '(') ifFalse: [ ^ false ].
	name := ((aString allButFirst copyUpTo: $:) copyWithout: $)) trimBoth.
	value := ((aString copyAfter: $:) copyUpTo: $)) trimBoth.
	name = 'prefers-color-scheme' ifTrue: [ ^ value = 'light' ].
	length := WbStyle new lengthFrom: value.
	name = 'min-width' ifTrue: [ ^ length notNil and: [ viewportWidth >= length ] ].
	name = 'max-width' ifTrue: [ ^ length notNil and: [ viewportWidth <= length ] ].
	^ false
]

{ #category : 'media queries' }
WbCssParser >> mediaMatches: aString [
	"Does a media query list apply to a screen of my viewport width? The empty list does."

	| queries |
	queries := (aString asLowercase substrings: ',') collect: [ :each | each trimBoth ].
	queries := queries reject: [ :each | each isEmpty ].
	^ queries isEmpty or: [ queries anySatisfy: [ :each | self mediaQueryMatches: each ] ]
]

{ #category : 'media queries' }
WbCssParser >> mediaQueryMatches: aString [

	| query negated |
	query := aString.
	negated := query beginsWith: 'not '.
	negated ifTrue: [ query := query allButFirst: 4 ].
	(query beginsWith: 'only ') ifTrue: [ query := query allButFirst: 5 ].
	^ ((' and ' split: query) allSatisfy: [ :each | self mediaFeatureMatches: each trimBoth ]) ~= negated
]

{ #category : 'parsing' }
WbCssParser >> parse: aString [

	^ self parse: aString into: WbStyleSheet new
]

{ #category : 'parsing' }
WbCssParser >> parse: aString into: aStyleSheet [
	"Add the rules in aString to aStyleSheet and answer it."

	sheet := aStyleSheet.
	self parseRules: (self withoutComments: aString).
	^ sheet
]

{ #category : 'private' }
WbCssParser >> parseRules: aString [
	"A stylesheet, or the contents of a conditional group rule, is a sequence of preludes each followed by a block in braces, or by a semicolon for statements such as @import."

	| in |
	in := ReadStream on: aString.
	[
	in skipSeparators.
	in atEnd ] whileFalse: [
		| prelude terminator |
		prelude := (self readPreludeFrom: in) trimBoth.
		terminator := in next.
		terminator = ${ ifTrue: [ self prelude: prelude block: (self readBlockFrom: in) ] ]
]

{ #category : 'private' }
WbCssParser >> prelude: aPrelude block: aBlock [

	aPrelude ifEmpty: [ ^ self ].
	aPrelude first = $@
		ifTrue: [ self atRule: aPrelude block: aBlock ]
		ifFalse: [ self addRuleWithSelectors: aPrelude declarations: aBlock ]
]

{ #category : 'private' }
WbCssParser >> readBlockFrom: aStream [
	"The opening brace has been consumed: answer everything up to the matching closing brace, which is consumed too."

	| depth |
	depth := 1.
	^ String streamContents: [ :out |
		[ aStream atEnd or: [ depth = 0 ] ] whileFalse: [
			| char |
			char := aStream next.
			char = ${ ifTrue: [ depth := depth + 1 ].
			char = $} ifTrue: [ depth := depth - 1 ].
			depth > 0 ifTrue: [
				out nextPut: char.
				(char = $" or: [ char = $' ]) ifTrue: [ self class copyStringFrom: aStream quote: char on: out ] ] ] ]
]

{ #category : 'private' }
WbCssParser >> readPreludeFrom: aStream [
	"Answer everything up to (and not including) the next brace or semicolon that is not inside a string or parentheses."

	| depth |
	depth := 0.
	^ String streamContents: [ :out |
		[ aStream atEnd or: [ depth = 0 and: [ '{};' includes: aStream peek ] ] ] whileFalse: [
			| char |
			char := aStream next.
			out nextPut: char.
			('([' includes: char) ifTrue: [ depth := depth + 1 ].
			(')]' includes: char) ifTrue: [ depth := depth - 1 max: 0 ].
			(char = $" or: [ char = $' ]) ifTrue: [ self class copyStringFrom: aStream quote: char on: out ] ] ]
]

{ #category : 'accessing' }
WbCssParser >> viewportWidth: aNumber [

	viewportWidth := aNumber
]

{ #category : 'private' }
WbCssParser >> withoutComments: aString [

	| in |
	(aString includesSubstring: '/*') ifFalse: [ ^ aString ].
	in := ReadStream on: aString.
	^ String streamContents: [ :out |
		[ in atEnd ] whileFalse: [
			out nextPutAll: (in upToAll: '/*').
			in upToAll: '*/'.
			out space ] ]
]
