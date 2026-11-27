"
I am the Bloc element for a block-level box. I take the width my parent offers, or a fraction of it, limited by an optional fixed width and an optional maximum width (the layout constraint maxWidth: is not honoured by BlLinearLayout for children that match their parent). Where my width depends on my contents, as in a flex item or a float, I take my fixed width if I have one.

As an item of a flex container or of a row of floats (see WbFlexLayout) I know my flex grow factor, the fraction of the container that I want, whether I am pushed to the far end, and whether I am a filler: the item holding the content that flows beside floats.

I can be the containing block of absolutely positioned boxes. Those are children that my layout ignores; I measure and place them myself, according to their offsets, once my own extent is known.
"
Class {
	#name : 'WbBlockElement',
	#superclass : 'BlElement',
	#instVars : [
		'fixedWidth',
		'maximumWidth',
		'widthFraction',
		'basisFraction',
		'flexGrow',
		'pushed',
		'filler',
		'offsets',
		'absoluteChildren',
		'fixedHeight',
		'minimumHeight',
		'centered'
	],
	#category : 'WbBrowser-Rendering',
	#package : 'WbBrowser',
	#tag : 'Rendering'
}

{ #category : 'accessing' }
WbBlockElement >> absoluteChildren [
	"Answer the absolutely positioned boxes of which I am the containing block."

	^ absoluteChildren ifNil: [ #(  ) ]
]

{ #category : 'adding' }
WbBlockElement >> addAbsolute: aBlockElement [
	"Add an absolutely positioned box of which I am the containing block. It may stick out of me, and it is shown above my other children."

	absoluteChildren ifNil: [ absoluteChildren := OrderedCollection new ].
	absoluteChildren add: aBlockElement.
	aBlockElement constraintsDo: [ :constraints | constraints ignoreByLayout ].
	aBlockElement elevation: (BlRelativeElevation elevation: 10).
	self clipChildren: false.
	self addChild: aBlockElement
]

{ #category : 'accessing' }
WbBlockElement >> basisFraction [
	"As an item: the fraction of the width of my container that I take, or nil when my contents decide."

	^ basisFraction
]

{ #category : 'accessing' }
WbBlockElement >> basisFraction: aNumber [

	basisFraction := aNumber
]

{ #category : 'accessing' }
WbBlockElement >> centered: aBoolean [

	centered := aBoolean.
	self requestLayout
]

{ #category : 'accessing' }
WbBlockElement >> filler: aBoolean [

	filler := aBoolean
]

{ #category : 'accessing' }
WbBlockElement >> fixedHeight: aNumber [

	fixedHeight := aNumber.
	self requestLayout
]

{ #category : 'accessing' }
WbBlockElement >> fixedWidth: aNumber [

	fixedWidth := aNumber.
	self requestLayout
]

{ #category : 'accessing' }
WbBlockElement >> flexGrow [

	^ flexGrow ifNil: [ 0 ]
]

{ #category : 'accessing' }
WbBlockElement >> flexGrow: aNumber [

	flexGrow := aNumber
]

{ #category : 'testing' }
WbBlockElement >> isCenteredBlock [

	^ centered ifNil: [ false ]
]

{ #category : 'testing' }
WbBlockElement >> isFiller [

	^ filler ifNil: [ false ]
]

{ #category : 'testing' }
WbBlockElement >> isPushed [

	^ pushed ifNil: [ false ]
]

{ #category : 'accessing' }
WbBlockElement >> maximumWidth [

	^ maximumWidth
]

{ #category : 'accessing' }
WbBlockElement >> maximumWidth: aNumber [

	maximumWidth := aNumber.
	self requestLayout
]

{ #category : 'layout - absolute' }
WbBlockElement >> measureAbsolute: aChild [
	"Measure a box positioned in me. With both offsets in a direction it stretches between them; with the fraction of my width that it asks for it takes that; otherwise its contents decide, within the room there is."

	| extent left right top bottom room widthSpec heightSpec |
	extent := self measuredExtent.
	top := self pixelsOf: aChild offsets first within: extent y.
	right := self pixelsOf: aChild offsets second within: extent x.
	bottom := self pixelsOf: aChild offsets third within: extent y.
	left := self pixelsOf: aChild offsets fourth within: extent x.
	room := extent x - (left ifNil: [ 0 ]) - (right ifNil: [ 0 ]) max: 0.
	widthSpec := aChild basisFraction
		ifNotNil: [ :fraction | BlMeasurementSpec exact: (extent x * fraction) floor ]
		ifNil: [
			(left notNil and: [ right notNil ])
				ifTrue: [ BlMeasurementSpec exact: room ]
				ifFalse: [ BlMeasurementSpec atMost: room ] ].
	heightSpec := (top notNil and: [ bottom notNil ])
		ifTrue: [ BlMeasurementSpec exact: (extent y - top - bottom max: 0) ]
		ifFalse: [ BlMeasurementSpec unspecified ].
	aChild measure: (BlExtentMeasurementSpec widthSpec: widthSpec heightSpec: heightSpec)
]

{ #category : 'layout' }
WbBlockElement >> measureSelf: anExtentMeasurementSpec [
	"Decide on my width (see #widthSpecFor:) and on my height: my fixed height if I have one, or else what my contents need, but at least my minimum height."

	| widthSpec |
	widthSpec := self widthSpecFor: anExtentMeasurementSpec widthSpec.
	super onMeasure: (BlExtentMeasurementSpec
		widthSpec: widthSpec
		heightSpec: (fixedHeight
			ifNil: [ anExtentMeasurementSpec heightSpec ]
			ifNotNil: [ BlMeasurementSpec exact: fixedHeight ])).
	(minimumHeight isNil or: [ fixedHeight notNil or: [ self measuredHeight >= minimumHeight ] ]) ifTrue: [ ^ self ].
	super onMeasure: (BlExtentMeasurementSpec
		widthSpec: (BlMeasurementSpec exact: self measuredWidth)
		heightSpec: (BlMeasurementSpec exact: minimumHeight))
]

{ #category : 'accessing' }
WbBlockElement >> minimumHeight: aNumber [

	minimumHeight := aNumber.
	self requestLayout
]

{ #category : 'accessing' }
WbBlockElement >> offsets [
	"As an absolutely positioned box: my top, right, bottom and left offsets in my containing block. Each is nil, a number of pixels, or an association from #percent to a percentage."

	^ offsets
]

{ #category : 'accessing' }
WbBlockElement >> offsets: anArray [

	offsets := anArray
]

{ #category : 'layout' }
WbBlockElement >> onLayout: aBounds context: aBlElementBoundsUpdateContext [

	super onLayout: aBounds context: aBlElementBoundsUpdateContext.
	absoluteChildren ifNil: [ ^ self ].
	absoluteChildren do: [ :each |
		each
			applyLayoutIn: ((self positionOfAbsolute: each) extent: each measuredExtent)
			context: aBlElementBoundsUpdateContext ]
]

{ #category : 'layout' }
WbBlockElement >> onMeasure: anExtentMeasurementSpec [

	self measureSelf: anExtentMeasurementSpec.
	absoluteChildren ifNotNil: [ absoluteChildren do: [ :each | self measureAbsolute: each ] ]
]

{ #category : 'layout - absolute' }
WbBlockElement >> pixelsOf: anOffset within: aNumber [
	"Answer the number of pixels of an offset in a containing block of the given size, or nil."

	anOffset ifNil: [ ^ nil ].
	^ anOffset isNumber
		ifTrue: [ anOffset ]
		ifFalse: [ aNumber * anOffset value / 100 ]
]

{ #category : 'layout - absolute' }
WbBlockElement >> positionOfAbsolute: aChild [
	"Answer where a measured box positioned in me goes. In a direction without offset it is placed at my origin."

	| x y |
	x := (self pixelsOf: aChild offsets fourth within: self width) ifNil: [
		(self pixelsOf: aChild offsets second within: self width)
			ifNil: [ 0 ]
			ifNotNil: [ :right | self width - right - aChild measuredWidth ] ].
	y := (self pixelsOf: aChild offsets first within: self height) ifNil: [
		(self pixelsOf: aChild offsets third within: self height)
			ifNil: [ 0 ]
			ifNotNil: [ :bottom | self height - bottom - aChild measuredHeight ] ].
	^ x @ y
]

{ #category : 'accessing' }
WbBlockElement >> pushed: aBoolean [

	pushed := aBoolean
]

{ #category : 'accessing' }
WbBlockElement >> widthFraction: aNumber [

	widthFraction := aNumber.
	self requestLayout
]

{ #category : 'layout' }
WbBlockElement >> widthSpecFor: aMeasurementSpec [
	"Answer the specification with which to measure my width: what is offered or a fraction of it, limited by my fixed and maximum widths. The fraction only applies to an exact width: that is the width of my parent, whereas a maximum may be offered more than once while my parent finds out how wide it is itself. Offered a maximum, I take my fixed width and do not let my contents decide."

	| offered wanted |
	aMeasurementSpec isUnspecified ifTrue: [ ^ aMeasurementSpec ].
	offered := aMeasurementSpec size.
	wanted := offered.
	(widthFraction notNil and: [ aMeasurementSpec isExact ]) ifTrue: [ wanted := (offered * widthFraction) floor ].
	fixedWidth ifNotNil: [ wanted := wanted min: fixedWidth ].
	maximumWidth ifNotNil: [ wanted := wanted min: maximumWidth ].
	(wanted >= offered and: [ fixedWidth isNil or: [ aMeasurementSpec isExact ] ]) ifTrue: [ ^ aMeasurementSpec ].
	^ BlMeasurementSpec exact: wanted
]
