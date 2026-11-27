"
I am a compound selector: the conditions a single element must meet, such as a.external[href^=""http""]:first-child. A WbCssSelector chains instances of me with combinators.

Pseudo-elements and the pseudo-classes I do not know about (the dynamic ones like :hover, among others) make me never match.
"
Class {
	#name : 'WbCssCompound',
	#superclass : 'Object',
	#instVars : [
		'tag',
		'id',
		'classes',
		'attributeTests',
		'pseudoTests',
		'never'
	],
	#category : 'WbBrowser-CSS',
	#package : 'WbBrowser',
	#tag : 'CSS'
}

{ #category : 'constants' }
WbCssCompound class >> functionalPseudoClasses [

	^ #( 'nth-child' 'nth-last-child' 'nth-of-type' 'not' 'is' 'where' 'matches' )
]

{ #category : 'instance creation' }
WbCssCompound class >> readFrom: aStream [
	"Read a compound selector from a stream on a selector. Signals an Error when there is none."

	| start result |
	start := aStream position.
	result := self new parseFrom: aStream.
	aStream position = start ifTrue: [ self error: 'Selector expected' ].
	^ result
]

{ #category : 'constants' }
WbCssCompound class >> supportedPseudoClasses [

	^ #( 'first-child' 'last-child' 'only-child' 'nth-child' 'nth-last-child' 'first-of-type' 'last-of-type' 'only-of-type' 'nth-of-type' 'root' 'scope' 'link' 'any-link' 'not' 'is' 'where' 'matches' 'empty' 'checked' 'disabled' )
]

{ #category : 'parsing' }
WbCssCompound >> argumentOf: aName from: aString [

	aString ifNil: [ ^ nil ].
	(aName beginsWith: 'nth-') ifTrue: [ ^ self formulaFrom: aString ].
	(self class functionalPseudoClasses includes: aName) ifTrue: [
		^ (WbCssParser split: aString at: $,) collect: [ :each | WbCssSelector fromString: each ] ].
	^ aString
]

{ #category : 'matching' }
WbCssCompound >> attributeTest: aTest matches: anElement [

	| actual operator expected |
	actual := (anElement attributeAt: aTest first) ifNil: [ ^ false ].
	operator := aTest second ifNil: [ ^ true ].
	expected := aTest third.
	operator = '=' ifTrue: [ ^ actual = expected ].
	operator = '~=' ifTrue: [ ^ actual substrings includes: expected ].
	operator = '|=' ifTrue: [ ^ actual = expected or: [ actual beginsWith: expected , '-' ] ].
	expected ifEmpty: [ ^ false ].
	operator = '^=' ifTrue: [ ^ actual beginsWith: expected ].
	operator = '$=' ifTrue: [ ^ actual endsWith: expected ].
	^ actual includesSubstring: expected
]

{ #category : 'accessing' }
WbCssCompound >> classes [

	^ classes
]

{ #category : 'parsing' }
WbCssCompound >> formulaFrom: aString [
	"Answer the array { a. b } for an argument of the form an+b, as used by :nth-child()."

	| text index a b |
	text := aString asLowercase reject: [ :each | each isSeparator ].
	text = 'odd' ifTrue: [ ^ #( 2 1 ) ].
	text = 'even' ifTrue: [ ^ #( 2 0 ) ].
	(text includesSubstring: 'of') ifTrue: [ self error: 'Unsupported' ].
	index := text indexOf: $n.
	index = 0 ifTrue: [ ^ { 0. (self integerFrom: text) } ].
	a := text first: index - 1.
	a := (a isEmpty or: [ a = '+' ])
		ifTrue: [ 1 ]
		ifFalse: [ a = '-' ifTrue: [ -1 ] ifFalse: [ self integerFrom: a ] ].
	b := text allButFirst: index.
	b := b ifEmpty: [ 0 ] ifNotEmpty: [ self integerFrom: b ].
	^ { a. b }
]

{ #category : 'accessing' }
WbCssCompound >> id [

	^ id
]

{ #category : 'initialization' }
WbCssCompound >> initialize [

	super initialize.
	classes := attributeTests := pseudoTests := #(  ).
	never := false
]

{ #category : 'parsing' }
WbCssCompound >> integerFrom: aString [

	^ (aString copyWithout: $+) asInteger ifNil: [ self error: 'Integer expected' ]
]

{ #category : 'parsing' }
WbCssCompound >> isIdentifierPart: aCharacter [

	^ aCharacter notNil and: [
		aCharacter isAlphaNumeric or: [ ('_-\' includes: aCharacter) or: [ aCharacter codePoint > 127 ] ] ]
]

{ #category : 'matching' }
WbCssCompound >> matches: anElement [

	| actual |
	(never or: [ anElement isDocument ]) ifTrue: [ ^ false ].
	(tag notNil and: [ tag ~= anElement tag ]) ifTrue: [ ^ false ].
	(id notNil and: [ id ~= anElement id ]) ifTrue: [ ^ false ].
	classes ifNotEmpty: [
		actual := anElement classes.
		(classes allSatisfy: [ :each | actual includes: each ]) ifFalse: [ ^ false ] ].
	^ (attributeTests allSatisfy: [ :each | self attributeTest: each matches: anElement ]) and: [
		pseudoTests allSatisfy: [ :each | self pseudoTest: each matches: anElement ] ]
]

{ #category : 'testing' }
WbCssCompound >> neverMatches [

	^ never
]

{ #category : 'parsing' }
WbCssCompound >> parseFrom: aStream [
	"Read my conditions, stopping at whitespace or a combinator."

	(aStream peekFor: $*) ifFalse: [
		(self isIdentifierPart: aStream peek) ifTrue: [ tag := (self readIdentifierFrom: aStream) asLowercase ] ].
	[ aStream atEnd ] whileFalse: [
		| char |
		char := aStream peek.
		('#.[:' includes: char) ifFalse: [ ^ self ].
		aStream next.
		char = $# ifTrue: [ id := self readIdentifierFrom: aStream ].
		char = $. ifTrue: [ classes := classes copyWith: (self readIdentifierFrom: aStream) ].
		char = $[ ifTrue: [ self readAttributeTestFrom: aStream ].
		char = $: ifTrue: [ self readPseudoFrom: aStream ] ]
]

{ #category : 'matching' }
WbCssCompound >> position: index of: count matches: aName argument: aFormula [
	"Structural pseudo-classes: does the element at index among count siblings qualify?"

	| position |
	(aName beginsWith: 'first') ifTrue: [ ^ index = 1 ].
	(aName beginsWith: 'last') ifTrue: [ ^ index = count ].
	(aName beginsWith: 'only') ifTrue: [ ^ count = 1 ].
	position := (aName beginsWith: 'nth-last')
		ifTrue: [ count - index + 1 ]
		ifFalse: [ index ].
	aFormula first = 0 ifTrue: [ ^ position = aFormula second ].
	^ position - aFormula second \\ aFormula first = 0 and: [ position - aFormula second // aFormula first >= 0 ]
]

{ #category : 'matching' }
WbCssCompound >> pseudoTest: aTest matches: anElement [

	| name argument siblings |
	name := aTest first.
	argument := aTest second.
	name = 'not' ifTrue: [ ^ argument noneSatisfy: [ :each | each matches: anElement ] ].
	(#( 'is' 'where' 'matches' ) includes: name) ifTrue: [ ^ argument anySatisfy: [ :each | each matches: anElement ] ].
	(#( 'root' 'scope' ) includes: name) ifTrue: [ ^ anElement parent notNil and: [ anElement parent isDocument ] ].
	(#( 'link' 'any-link' ) includes: name) ifTrue: [ ^ anElement tag = 'a' and: [ anElement hasAttribute: 'href' ] ].
	name = 'empty' ifTrue: [ ^ anElement children isEmpty ].
	name = 'checked' ifTrue: [ ^ (anElement hasAttribute: 'checked') or: [ anElement hasAttribute: 'selected' ] ].
	name = 'disabled' ifTrue: [ ^ anElement hasAttribute: 'disabled' ].
	siblings := anElement elementSiblings.
	(name endsWith: 'of-type') ifTrue: [ siblings := siblings select: [ :each | each tag = anElement tag ] ].
	^ self
		position: (siblings identityIndexOf: anElement)
		of: siblings size
		matches: name
		argument: argument
]

{ #category : 'parsing' }
WbCssCompound >> readArgumentFrom: aStream [
	"The opening parenthesis has been consumed: answer everything up to the matching one."

	| depth |
	depth := 1.
	^ String streamContents: [ :out |
		[ aStream atEnd or: [ depth = 0 ] ] whileFalse: [
			| char |
			char := aStream next.
			char = $( ifTrue: [ depth := depth + 1 ].
			char = $) ifTrue: [ depth := depth - 1 ].
			depth > 0 ifTrue: [ out nextPut: char ] ] ]
]

{ #category : 'parsing' }
WbCssCompound >> readAttributeTestFrom: aStream [
	"The opening bracket has been consumed. An attribute test is an array with the name, the operator and the value; the last two are nil when only the presence of the attribute is tested."

	| name operator value |
	aStream skipSeparators.
	name := (self readIdentifierFrom: aStream) asLowercase.
	aStream skipSeparators.
	(aStream peekFor: $]) ifTrue: [ ^ attributeTests := attributeTests copyWith: { name. nil. nil } ].
	operator := String streamContents: [ :out |
		[ aStream atEnd not and: [ '~|^$*=' includes: aStream peek ] ] whileTrue: [ out nextPut: aStream next ] ].
	(#( '=' '~=' '|=' '^=' '$=' '*=' ) includes: operator) ifFalse: [ self error: 'Attribute operator expected' ].
	aStream skipSeparators.
	value := self readAttributeValueFrom: aStream.
	aStream upTo: $].
	attributeTests := attributeTests copyWith: { name. operator. value }
]

{ #category : 'parsing' }
WbCssCompound >> readAttributeValueFrom: aStream [

	| quote |
	quote := aStream peek.
	(quote = $" or: [ quote = $' ]) ifTrue: [
		aStream next.
		^ aStream upTo: quote ].
	^ String streamContents: [ :out |
		[ aStream atEnd or: [ aStream peek isSeparator or: [ aStream peek = $] ] ] ] whileFalse: [ out nextPut: aStream next ] ]
]

{ #category : 'parsing' }
WbCssCompound >> readIdentifierFrom: aStream [
	"Answer the identifier at the start of aStream. A backslash escapes the character that follows it."

	| result |
	result := String streamContents: [ :out |
		[ self isIdentifierPart: aStream peek ] whileTrue: [
			| char |
			char := aStream next.
			(char = $\ and: [ aStream atEnd not ]) ifTrue: [ char := aStream next ].
			out nextPut: char ] ].
	result ifEmpty: [ self error: 'Identifier expected' ].
	^ result
]

{ #category : 'parsing' }
WbCssCompound >> readPseudoFrom: aStream [
	"The colon has been consumed. A pseudo-class test is an array with the name and the parsed argument."

	| name argument |
	(aStream peekFor: $:) ifTrue: [ never := true ].
	name := (self readIdentifierFrom: aStream) asLowercase.
	argument := (aStream peekFor: $() ifTrue: [ self readArgumentFrom: aStream ].
	(self class supportedPseudoClasses includes: name) ifFalse: [ never := true ].
	((self class functionalPseudoClasses includes: name) and: [ argument isNil ]) ifTrue: [ never := true ].
	never ifTrue: [ ^ self ].
	pseudoTests := pseudoTests copyWith: { name. (self argumentOf: name from: argument) }
]

{ #category : 'accessing' }
WbCssCompound >> specificity [

	^ (id ifNil: [ 0 ] ifNotNil: [ 10000 ])
		+ (classes size + attributeTests size + pseudoTests size * 100)
		+ (tag ifNil: [ 0 ] ifNotNil: [ 1 ])
]

{ #category : 'accessing' }
WbCssCompound >> tag [

	^ tag
]
