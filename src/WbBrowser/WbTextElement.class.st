"
I am the text element of a word. With a line height I am as high as that, with my text centred vertically in me, as CSS does with the half-leading above and below the glyphs. The text may stick out of me when the line height is smaller than the height of the font.
"
Class {
	#name : 'WbTextElement',
	#superclass : 'BlTextElement',
	#instVars : [
		'lineHeight',
		'leading'
	],
	#category : 'WbBrowser-Rendering',
	#package : 'WbBrowser',
	#tag : 'Rendering'
}

{ #category : 'drawing' }
WbTextElement >> aeDrawGeometryOn: aeCanvas [

	self leading = 0 ifTrue: [ ^ super aeDrawGeometryOn: aeCanvas ].
	aeCanvas restoreContextAfter: [
		aeCanvas pathTranslate: 0 @ self leading.
		super aeDrawGeometryOn: aeCanvas ]
]

{ #category : 'accessing' }
WbTextElement >> baselineOffset [

	^ super baselineOffset + self leading
]

{ #category : 'accessing' }
WbTextElement >> leading [
	"Answer the distance from my top to the top of my text: half of what my line height adds to the height of the font, negative when it takes away."

	^ leading ifNil: [ 0 ]
]

{ #category : 'accessing' }
WbTextElement >> lineHeight: aNumber [

	lineHeight := aNumber.
	self requestLayout
]

{ #category : 'layout' }
WbTextElement >> onMeasure: anExtentMeasurementSpec [

	super onMeasure: anExtentMeasurementSpec.
	lineHeight ifNil: [ ^ leading := 0 ].
	leading := lineHeight - self measuredHeight / 2.
	self measuredExtent: self measuredWidth @ lineHeight
]
