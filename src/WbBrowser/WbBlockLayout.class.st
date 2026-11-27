"
I lay out the children of a block one below the other, as BlLinearLayout does for a vertical orientation, but I honour negative margins: BlLinearLayout counts them when it measures and ignores them when it positions the children.

A child with a negative top margin is pulled up over what precedes it; with negative horizontal margins it is wider than my element and sticks out of it. A child that matches its parent gets the width that is left; when my own width depends on my contents, such children are measured again once it is known. A WbBlockElement that says it is centered is put in the middle.
"
Class {
	#name : 'WbBlockLayout',
	#superclass : 'BlLayout',
	#category : 'WbBrowser-Rendering',
	#package : 'WbBrowser',
	#tag : 'Rendering'
}

{ #category : 'layout' }
WbBlockLayout >> layout: anElement in: aRectangle context: aBlElementBoundsUpdateContext [

	| y inner |
	self layoutIgnored: anElement context: aBlElementBoundsUpdateContext.
	y := anElement padding top.
	inner := aRectangle width - anElement padding width.
	self measuredChildren: anElement do: [ :each |
		| x |
		x := anElement padding left + each margin left.
		(each isCenteredBlock and: [ inner > each measuredWidth ]) ifTrue: [ x := anElement padding left + (inner - each measuredWidth / 2) ].
		y := y + each margin top.
		each applyLayoutIn: (x @ y extent: each measuredExtent) context: aBlElementBoundsUpdateContext.
		y := y + each measuredHeight + each margin bottom ]
]

{ #category : 'measure' }
WbBlockLayout >> measure: aChild in: anElement widthSpec: widthSpec heightSpec: heightSpec [
	"Measure a child, given the specifications for the extent of its parent. Its height is up to the child, unless it wants to match a parent of which the height is known."

	| vertical |
	vertical := aChild constraints vertical resizer.
	aChild measure: (BlExtentMeasurementSpec
		widthSpec: (self
			measurementSpecFor: widthSpec
			usedSize: anElement padding width + aChild margin width
			resizer: aChild constraints horizontal resizer)
		heightSpec: (self
			measurementSpecFor: ((vertical isMatchParent and: [ heightSpec isExact ])
				ifTrue: [ heightSpec ]
				ifFalse: [ BlMeasurementSpec unspecified ])
			usedSize: anElement padding height + aChild margin height
			resizer: vertical))
]

{ #category : 'measure' }
WbBlockLayout >> measure: anElement with: anExtentSpec [

	| children width height |
	children := OrderedCollection new.
	self measuredChildren: anElement do: [ :each | children add: each ].
	children do: [ :each | self measure: each in: anElement widthSpec: anExtentSpec widthSpec heightSpec: anExtentSpec heightSpec ].
	width := self
		sizeFor: anExtentSpec widthSpec
		content: (children inject: 0 into: [ :max :each | max max: each measuredWidth + each margin width ]) + anElement padding width.
	anExtentSpec widthSpec isExact ifFalse: [
		children do: [ :each |
			each constraints horizontal resizer isMatchParent ifTrue: [
				self measure: each in: anElement widthSpec: (BlMeasurementSpec exact: width) heightSpec: anExtentSpec heightSpec ] ] ].
	height := (children inject: anElement padding height into: [ :sum :each | sum + each measuredHeight + each margin height ]) max: 0.
	anElement measuredExtent: width @ (self sizeFor: anExtentSpec heightSpec content: height).
	self measureIgnored: anElement with: anExtentSpec
]

{ #category : 'measure' }
WbBlockLayout >> sizeFor: aMeasurementSpec content: aNumber [

	aMeasurementSpec isExact ifTrue: [ ^ aMeasurementSpec size ].
	aMeasurementSpec isAtMost ifTrue: [ ^ aNumber min: aMeasurementSpec size ].
	^ aNumber
]
