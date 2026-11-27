"
I am an element of the document tree: a lowercase tag name, a dictionary of attributes (lowercase names) and an ordered collection of child nodes.
"
Class {
	#name : 'WbElement',
	#superclass : 'WbNode',
	#instVars : [
		'tag',
		'attributes',
		'children',
		'classes'
	],
	#category : 'WbBrowser-DOM',
	#package : 'WbBrowser',
	#tag : 'DOM'
}

{ #category : 'adding' }
WbElement >> addChild: aNode [

	aNode parent: self.
	^ children add: aNode
]

{ #category : 'enumerating' }
WbElement >> allElementsDo: aBlock [
	"Evaluate aBlock for each of my descendant elements, in document order."

	children do: [ :each |
		each isElement ifTrue: [
			aBlock value: each.
			each allElementsDo: aBlock ] ]
]

{ #category : 'accessing' }
WbElement >> attributeAt: aName [

	^ attributes at: aName ifAbsent: [ nil ]
]

{ #category : 'accessing' }
WbElement >> attributeAt: aName ifAbsent: aBlock [

	^ attributes at: aName ifAbsent: aBlock
]

{ #category : 'accessing' }
WbElement >> attributeAt: aName put: aString [

	^ attributes at: aName put: aString
]

{ #category : 'accessing' }
WbElement >> attributes [

	^ attributes
]

{ #category : 'accessing' }
WbElement >> children [

	^ children
]

{ #category : 'accessing' }
WbElement >> classes [
	"Answer the names in my class attribute."

	^ classes ifNil: [ classes := (attributes at: 'class' ifAbsent: [ String new ]) substrings asArray ]
]

{ #category : 'accessing' }
WbElement >> elementSiblings [
	"Answer the element children of my parent, myself included."

	parent ifNil: [ ^ { self } ].
	^ parent children select: [ :each | each isElement ]
]

{ #category : 'enumerating' }
WbElement >> elementsNamed: aTag [

	| result |
	result := OrderedCollection new.
	self allElementsDo: [ :each | each tag = aTag ifTrue: [ result add: each ] ].
	^ result
]

{ #category : 'enumerating' }
WbElement >> firstElementNamed: aTag [

	self allElementsDo: [ :each | each tag = aTag ifTrue: [ ^ each ] ].
	^ nil
]

{ #category : 'testing' }
WbElement >> hasAttribute: aName [

	^ attributes includesKey: aName
]

{ #category : 'accessing' }
WbElement >> id [

	^ attributes at: 'id' ifAbsent: [ nil ]
]

{ #category : 'initialization' }
WbElement >> initialize [

	super initialize.
	attributes := Dictionary new.
	children := OrderedCollection new
]

{ #category : 'testing' }
WbElement >> isElement [

	^ true
]

{ #category : 'accessing' }
WbElement >> previousElementSibling [

	| siblings index |
	siblings := self elementSiblings.
	index := siblings identityIndexOf: self.
	^ index > 1
		ifTrue: [ siblings at: index - 1 ]
		ifFalse: [ nil ]
]

{ #category : 'printing' }
WbElement >> printOn: aStream [

	aStream << '<' << tag asString.
	attributes keysAndValuesDo: [ :key :value | aStream space; << key; << '="'; << value; << '"' ].
	aStream << '>'
]

{ #category : 'accessing' }
WbElement >> tag [

	^ tag
]

{ #category : 'accessing' }
WbElement >> tag: aString [

	tag := aString
]

{ #category : 'accessing' }
WbElement >> textContent [

	^ String streamContents: [ :out | children do: [ :each | out nextPutAll: each textContent ] ]
]
