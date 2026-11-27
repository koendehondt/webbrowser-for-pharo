"
I am shown in the place of an element that cannot be rendered, such as a video or an iframe: a grey rectangle of the size of that element, with a text in its centre saying what is missing. The text is left out when it does not fit.

Like an image, I am scaled down when there is less room than I want.
"
Class {
	#name : 'WbPlaceholderElement',
	#superclass : 'WbImageElement',
	#instVars : [
		'label'
	],
	#category : 'WbBrowser-Rendering',
	#package : 'WbBrowser',
	#tag : 'Rendering'
}

{ #category : 'initialization' }
WbPlaceholderElement >> initialize [

	super initialize.
	wantedExtent := nil.
	self background: (Color gray: 0.85).
	label := BlTextElement new.
	self addChild: label
]

{ #category : 'accessing' }
WbPlaceholderElement >> labelText [

	^ label text asString
]

{ #category : 'accessing' }
WbPlaceholderElement >> labelText: aString [

	label text: (aString asRopedText
		fontSize: 13;
		foreground: (Color gray: 0.35);
		yourself).
	self requestLayout
]

{ #category : 'layout' }
WbPlaceholderElement >> onLayout: aBounds context: aBlElementBoundsUpdateContext [
	"Put my label in my centre, or leave it out when it does not fit."

	| extent origin |
	extent := label measuredExtent.
	origin := aBounds extent - extent / 2.
	(origin x >= 0 and: [ origin y >= 0 ]) ifFalse: [
		origin := 0 @ 0.
		extent := 0 @ 0 ].
	label applyLayoutIn: (origin extent: extent) context: aBlElementBoundsUpdateContext
]

{ #category : 'layout' }
WbPlaceholderElement >> onMeasure: anExtentMeasurementSpec [
	"Without an extent that is wanted of me, I am just large enough for my label."

	label measure: (BlExtentMeasurementSpec widthSpec: BlMeasurementSpec unspecified heightSpec: BlMeasurementSpec unspecified).
	wantedExtent
		ifNotNil: [ super onMeasure: anExtentMeasurementSpec ]
		ifNil: [ self measuredExtent: (label measuredExtent + (12 @ 6)) ceiling ]
]

{ #category : 'testing' }
WbPlaceholderElement >> showsLabel [

	^ label width > 0
]
