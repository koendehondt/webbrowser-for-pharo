"
I am the Bloc element for an image. Until my form arrives I am a grey placeholder.

I decide on my own extent when I am measured: the extent that is wanted (the natural extent of the image, or what the width and height attributes ask for), scaled down in proportion when there is less room. My form is scaled to whatever extent I end up with.

The room is the width that is being offered to the line I am on, not the width that line has: where it shrinks to fit its contents, as in a float, its width depends on mine. A flow layout does not tell its children how much room there is (a child that fits its content gets an unspecified width), so I look at the measurement specification of my parent.
"
Class {
	#name : 'WbImageElement',
	#superclass : 'BlElement',
	#instVars : [
		'form',
		'wantedExtent',
		'shownExtent'
	],
	#category : 'WbBrowser-Rendering',
	#package : 'WbBrowser',
	#tag : 'Rendering'
}

{ #category : 'accessing' }
WbImageElement >> form: aForm extent: aPoint [
	"Show aForm, at the given extent if there is room for it."

	form := aForm.
	shownExtent := nil.
	self wantedExtent: aPoint.
	self showForm
]

{ #category : 'initialization' }
WbImageElement >> initialize [

	super initialize.
	wantedExtent := 16 @ 16.
	self background: (Color gray alpha: 0.15).
	self constraintsDo: [ :constraints |
		constraints horizontal fitContent.
		constraints vertical fitContent ]
]

{ #category : 'layout' }
WbImageElement >> onExtentChanged [

	super onExtentChanged.
	self showForm
]

{ #category : 'layout' }
WbImageElement >> onMeasure: anExtentMeasurementSpec [

	| extent room |
	extent := wantedExtent.
	room := self roomFor: anExtentMeasurementSpec widthSpec.
	(room notNil and: [ room > 0 and: [ extent x > room ] ]) ifTrue: [ extent := extent * (room / extent x) ].
	self measuredExtent: (extent rounded max: 1 @ 1)
]

{ #category : 'layout' }
WbImageElement >> roomFor: aMeasurementSpec [
	"Answer the width available to me, or nil when there is no limit: what I am offered, or else what my parent is being offered."

	| parentSpec |
	aMeasurementSpec isUnspecified ifFalse: [ ^ aMeasurementSpec size ].
	self hasParent ifFalse: [ ^ nil ].
	parentSpec := self parent privatePreviousMeasurementSpec ifNil: [ ^ nil ].
	parentSpec widthSpec isUnspecified ifTrue: [ ^ nil ].
	^ parentSpec widthSpec size - self parent padding width
]

{ #category : 'private' }
WbImageElement >> showForm [
	"Make my form, scaled to my extent, my background."

	| extent |
	form ifNil: [ ^ self ].
	extent := self extent rounded.
	(extent x > 0 and: [ extent y > 0 ]) ifFalse: [ extent := wantedExtent rounded max: 1 @ 1 ].
	shownExtent = extent ifTrue: [ ^ self ].
	shownExtent := extent.
	self background: (BlBackground image: (form extent = extent
		ifTrue: [ form ]
		ifFalse: [ form scaledToExactSize: extent ]))
]

{ #category : 'accessing' }
WbImageElement >> wantedExtent [

	^ wantedExtent
]

{ #category : 'accessing' }
WbImageElement >> wantedExtent: aPoint [

	wantedExtent := aPoint.
	self requestLayout
]
