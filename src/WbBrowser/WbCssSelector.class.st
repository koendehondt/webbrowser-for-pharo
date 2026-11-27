"
I am a complex selector: compound selectors chained by combinators (descendant, child >, next sibling +, subsequent sibling ~), such as ul.menu > li a.

	(WbCssSelector fromString: 'ul.menu > li a') matches: anElement

Parsing signals an Error on a syntax error. Matching goes from right to left, starting with the element itself.
"
Class {
	#name : 'WbCssSelector',
	#superclass : 'Object',
	#instVars : [
		'source',
		'compounds',
		'combinators',
		'specificity'
	],
	#category : 'WbBrowser-CSS',
	#package : 'WbBrowser',
	#tag : 'CSS'
}

{ #category : 'instance creation' }
WbCssSelector class >> fromString: aString [

	^ self new parse: aString trimBoth
]

{ #category : 'accessing' }
WbCssSelector >> lastCompound [

	^ compounds last
]

{ #category : 'matching' }
WbCssSelector >> matches: anElement [

	^ self matches: anElement at: compounds size
]

{ #category : 'matching' }
WbCssSelector >> matches: anElement at: index [
	"Does anElement match my compound at index, and do the elements around it match the compounds to the left?"

	| combinator candidate |
	((compounds at: index) matches: anElement) ifFalse: [ ^ false ].
	index = 1 ifTrue: [ ^ true ].
	combinator := combinators at: index - 1.
	combinator = $> ifTrue: [ ^ anElement parent notNil and: [ self matches: anElement parent at: index - 1 ] ].
	combinator = $+ ifTrue: [
		^ anElement previousElementSibling
			ifNil: [ false ]
			ifNotNil: [ :previous | self matches: previous at: index - 1 ] ].
	combinator = $~ ifTrue: [
		^ (anElement elementSiblings copyUpTo: anElement) anySatisfy: [ :each | self matches: each at: index - 1 ] ].
	candidate := anElement parent.
	[ candidate isNil ] whileFalse: [
		(self matches: candidate at: index - 1) ifTrue: [ ^ true ].
		candidate := candidate parent ].
	^ false
]

{ #category : 'testing' }
WbCssSelector >> neverMatches [

	^ compounds anySatisfy: [ :each | each neverMatches ]
]

{ #category : 'parsing' }
WbCssSelector >> parse: aString [

	| in |
	source := aString.
	in := ReadStream on: aString.
	compounds := OrderedCollection new.
	combinators := OrderedCollection new.
	compounds add: (WbCssCompound readFrom: in).
	[ in atEnd ] whileFalse: [
		combinators add: (self readCombinatorFrom: in).
		compounds add: (WbCssCompound readFrom: in) ]
]

{ #category : 'printing' }
WbCssSelector >> printOn: aStream [

	aStream << source
]

{ #category : 'parsing' }
WbCssSelector >> readCombinatorFrom: aStream [
	"Answer the character of the combinator at the start of aStream; a space stands for the descendant combinator."

	| sawSpace char |
	sawSpace := false.
	[ aStream atEnd not and: [ aStream peek isSeparator ] ] whileTrue: [
		aStream next.
		sawSpace := true ].
	char := aStream peek.
	(char notNil and: [ '>+~' includes: char ]) ifTrue: [
		aStream next.
		aStream skipSeparators.
		^ char ].
	sawSpace ifFalse: [ self error: 'Combinator expected' ].
	^ Character space
]

{ #category : 'accessing' }
WbCssSelector >> specificity [

	^ specificity ifNil: [ specificity := compounds inject: 0 into: [ :sum :each | sum + each specificity ] ]
]
