Class {
	#name : 'WbPositionTest',
	#superclass : 'TestCase',
	#category : 'WbBrowser-Tests',
	#package : 'WbBrowser-Tests'
}

{ #category : 'running' }
WbPositionTest >> boundsOfText: aString in: anElement [
	"Answer the bounds, relative to anElement, of the first text element showing aString."

	anElement allChildrenBreadthFirstDo: [ :each |
		((each isKindOf: BlTextElement) and: [ each text asString trimBoth = aString ]) ifTrue: [
			^ (each bounds inParent: anElement) asRectangle ] ].
	^ nil
]

{ #category : 'running' }
WbPositionTest >> html [

	^ '<p>one</p><div class=box><p>two</p><p>two</p><span class=abs>abs</span></div><p>three</p>'
]

{ #category : 'running' }
WbPositionTest >> render: html css: css [
	"Answer the laid out root element for the given source, 400 pixels wide and without body margin."

	| renderer root |
	renderer := WbRenderer new.
	renderer styleSheet: (WbCssParser parse: css).
	root := renderer render: (WbHtmlParser parse: html).
	root padding: BlInsets empty.
	root constraintsDo: [ :constraints | constraints horizontal exact: 400 ].
	root forceLayout.
	^ root
]

{ #category : 'tests' }
WbPositionTest >> testAbsoluteElementsTakeNoRoom [

	| with without |
	with := self render: self html css: '.abs { position: absolute; top: 0; left: 0 }'.
	without := self render: self html css: '.abs { display: none }'.
	self assert: with height equals: without height.
	self assert: (self boundsOfText: 'three' in: with) equals: (self boundsOfText: 'three' in: without)
]

{ #category : 'tests' }
WbPositionTest >> testFixedIsPositionedInThePage [

	| root bounds |
	root := self render: self html css: '.box { position: relative; margin: 0 50px } .abs { position: fixed; top: 0; left: 0 }'.
	bounds := self boundsOfText: 'abs' in: root.
	self assert: bounds origin equals: 0 @ 0
]

{ #category : 'tests' }
WbPositionTest >> testPercentageOffsets [

	| root bounds |
	root := self render: self html css: '.abs { position: absolute; top: 0; left: 25% }'.
	bounds := self boundsOfText: 'abs' in: root.
	self assert: bounds left equals: 100
]

{ #category : 'tests' }
WbPositionTest >> testPercentageWidth [

	| root |
	root := self render: self html css: '.abs { position: absolute; top: 0; left: 0; width: 60% }'.
	self assert: root absoluteChildren size equals: 1.
	self assert: root absoluteChildren first width equals: 240
]

{ #category : 'tests' }
WbPositionTest >> testPositionedInThePage [

	| root bounds |
	root := self render: self html css: '.abs { position: absolute; top: 5px; left: 20px }'.
	bounds := self boundsOfText: 'abs' in: root.
	self assert: bounds origin equals: 20 @ 5.
	root := self render: self html css: '.abs { position: absolute; bottom: 0; right: 0 }'.
	bounds := self boundsOfText: 'abs' in: root.
	self assert: bounds right equals: 400.
	self assert: bounds bottom equals: root height
]

{ #category : 'tests' }
WbPositionTest >> testPositionedInThePositionedAncestor [

	| root box bounds |
	root := self render: self html css: '.box { position: relative; margin: 0 50px } .abs { position: absolute; top: 3px; right: 0 }'.
	box := root children second.
	bounds := self boundsOfText: 'abs' in: root.
	self assert: bounds right equals: 350.
	self assert: bounds top equals: box bounds inParent top + 3
]

{ #category : 'tests' }
WbPositionTest >> testStretchedBetweenOffsets [

	| root box overlay |
	root := self render: self html css: '.box { position: relative } .abs { position: absolute; top: 0; bottom: 0; left: 10px; right: 30px; background: #ff0000 }'.
	box := root children second.
	overlay := box children last.
	self assert: overlay width equals: 360.
	self assert: overlay height equals: box height.
	self assert: overlay bounds inParent left equals: 10
]

{ #category : 'tests' }
WbPositionTest >> testTheLineIsNotBroken [
	"An absolutely positioned element inside a paragraph does not interrupt its text."

	| root |
	root := self render: '<p>before <span class=abs>abs</span> after</p>' css: '.abs { position: absolute; top: 0; right: 0 }'.
	self assert: (self boundsOfText: 'before' in: root) top equals: (self boundsOfText: 'after' in: root) top.
	self assert: (self boundsOfText: 'abs' in: root) right equals: 400
]

{ #category : 'tests' }
WbPositionTest >> testWithoutOffsetsItStaysInTheFlow [

	| root |
	root := self render: self html css: '.abs { position: absolute }'.
	self assert: (self boundsOfText: 'abs' in: root) top >= (self boundsOfText: 'two' in: root) bottom.
	self assert: (self boundsOfText: 'three' in: root) top >= (self boundsOfText: 'abs' in: root) bottom
]
