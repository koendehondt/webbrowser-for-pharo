"
I am a collection of WbCssRules, possibly gathered from several sources (style elements and linked stylesheets, in document order).

To find the rules for an element quickly, selectors are indexed on the id, class or tag that their rightmost compound selector requires; only those candidates are matched in full.
"
Class {
	#name : 'WbStyleSheet',
	#superclass : 'Object',
	#instVars : [
		'ruleCount',
		'byId',
		'byClass',
		'byTag',
		'universal',
		'fontFaces'
	],
	#category : 'WbBrowser-CSS',
	#package : 'WbBrowser',
	#tag : 'CSS'
}

{ #category : 'adding' }
WbStyleSheet >> addFontFace: aFontFace [

	^ fontFaces add: aFontFace
]

{ #category : 'adding' }
WbStyleSheet >> addRule: aRule [

	ruleCount := ruleCount + 1.
	aRule order: ruleCount.
	aRule selectors do: [ :each | each neverMatches ifFalse: [ self index: each -> aRule ] ].
	^ aRule
]

{ #category : 'accessing' }
WbStyleSheet >> fontFaces [

	^ fontFaces
]

{ #category : 'private' }
WbStyleSheet >> index: anAssociation [
	"File a selector -> rule association under what the rightmost compound of the selector requires."

	| last |
	last := anAssociation key lastCompound.
	last id ifNotNil: [ :id | ^ (byId at: id ifAbsentPut: [ OrderedCollection new ]) add: anAssociation ].
	last classes ifNotEmpty: [ :names | ^ (byClass at: names first ifAbsentPut: [ OrderedCollection new ]) add: anAssociation ].
	last tag ifNotNil: [ :tag | ^ (byTag at: tag ifAbsentPut: [ OrderedCollection new ]) add: anAssociation ].
	universal add: anAssociation
]

{ #category : 'initialization' }
WbStyleSheet >> initialize [

	super initialize.
	ruleCount := 0.
	byId := Dictionary new.
	byClass := Dictionary new.
	byTag := Dictionary new.
	universal := OrderedCollection new.
	fontFaces := OrderedCollection new
]

{ #category : 'testing' }
WbStyleSheet >> isEmpty [

	^ ruleCount = 0
]

{ #category : 'accessing' }
WbStyleSheet >> ruleCount [

	^ ruleCount
]

{ #category : 'accessing' }
WbStyleSheet >> rulesFor: anElement [
	"Answer the rules with a selector matching anElement, in the order in which they must be applied: by increasing specificity of the matching selector, then by position in the stylesheet."

	| matches collect |
	matches := OrderedCollection new.
	collect := [ :candidates |
		candidates do: [ :each | (each key matches: anElement) ifTrue: [ matches add: each ] ] ].
	anElement id ifNotNil: [ :id | byId at: id ifPresent: collect ].
	anElement classes do: [ :each | byClass at: each ifPresent: collect ].
	byTag at: anElement tag ifPresent: collect.
	collect value: universal.
	matches size > 1 ifTrue: [
		matches sort: [ :a :b |
			a key specificity < b key specificity or: [
				a key specificity = b key specificity and: [ a value order <= b value order ] ] ] ].
	^ matches collect: [ :each | each value ]
]
