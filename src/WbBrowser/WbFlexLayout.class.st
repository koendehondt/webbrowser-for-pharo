"
I lay out the children of an element as the items of a horizontal CSS flex container.

Items get their content width. When they do not fit, they wrap to the next line if I am told to wrap, and shrink in proportion to their width otherwise. Free space goes to the items with a flex grow factor; what is left is distributed according to my justification (#start, #center, #end, #spaceBetween, #spaceAround), or put before the first pushed item. Within a line, items are aligned vertically (#stretch, #start, #center, #end).

My items must be WbBlockElements. Not supported: flex-basis, flex-shrink factors, order, align-self, baseline alignment and reversed directions.
"
Class {
	#name : 'WbFlexLayout',
	#superclass : 'BlLayout',
	#instVars : [
		'gap',
		'rowGap',
		'wrap',
		'justify',
		'align',
		'positions'
	],
	#category : 'WbBrowser-Rendering',
	#package : 'WbBrowser',
	#tag : 'Rendering'
}

{ #category : 'accessing' }
WbFlexLayout >> align: anObject [

	align := anObject
]

{ #category : 'measure' }
WbFlexLayout >> alignVertically: aLine at: y [
	"Set the vertical position of the items of a line and answer the height of the line."

	| height |
	height := aLine inject: 0 into: [ :max :each | max max: each measuredHeight ].
	aLine do: [ :each |
		| offset |
		offset := 0.
		(align = #stretch and: [ each measuredHeight < height ]) ifTrue: [
			self measure: each width: each measuredWidth atMost: nil height: height ].
		align = #center ifTrue: [ offset := height - each measuredHeight / 2 ].
		align = #end ifTrue: [ offset := height - each measuredHeight ].
		positions at: each put: 0 @ (y + offset) ].
	^ height
]

{ #category : 'measure' }
WbFlexLayout >> fits: aFiller after: aLine before: followingItems within: aWidth [
	"Can a filler share a line with the items before and after it? It can when it fits in the room they leave, or when that room is at least a third of the width, in which case the filler is made to fit."

	| room |
	(aLine isEmpty and: [ followingItems isEmpty ]) ifTrue: [ ^ true ].
	room := aWidth - (self widthOf: aLine) - (followingItems inject: 0 into: [ :sum :each | sum + each measuredWidth + gap ]).
	aLine ifNotEmpty: [ room := room - gap ].
	aFiller measuredWidth <= room ifTrue: [ ^ true ].
	room < (aWidth / 3) ifTrue: [ ^ false ].
	self measure: aFiller width: nil atMost: room height: nil.
	^ true
]

{ #category : 'accessing' }
WbFlexLayout >> gap: anObject [

	gap := anObject
]

{ #category : 'initialization' }
WbFlexLayout >> initialize [

	super initialize.
	gap := rowGap := 0.
	wrap := false.
	justify := #start.
	align := #stretch.
	positions := IdentityDictionary new
]

{ #category : 'accessing' }
WbFlexLayout >> justify: anObject [

	justify := anObject
]

{ #category : 'layout' }
WbFlexLayout >> layout: anElement in: aRectangle context: aBlElementBoundsUpdateContext [

	self layoutIgnored: anElement context: aBlElementBoundsUpdateContext.
	positions keysAndValuesDo: [ :item :position |
		item applyLayoutIn: (position extent: item measuredExtent) context: aBlElementBoundsUpdateContext ]
]

{ #category : 'measure' }
WbFlexLayout >> limitFor: widths within: aWidth [
	"Answer the width to which the widest of the given widths must be limited for their sum to be aWidth."

	| room count |
	room := aWidth.
	count := widths size.
	widths asSortedCollection do: [ :each |
		each * count > room ifTrue: [ ^ room / count ].
		room := room - each.
		count := count - 1 ].
	^ aWidth
]

{ #category : 'measure' }
WbFlexLayout >> linesOf: items within: aWidth [
	"Distribute the measured items over lines. There is one line, unless I wrap and the width is known. A filler that cannot share a line with the items around it goes below them all."

	| lines line add postponed |
	items ifEmpty: [ ^ #(  ) ].
	(wrap and: [ aWidth notNil ]) ifFalse: [ ^ { items } ].
	lines := OrderedCollection new.
	line := OrderedCollection new.
	add := [ :item |
		(line notEmpty and: [ (self widthOf: line) + gap + item measuredWidth > (aWidth + 0.5) ]) ifTrue: [
			lines add: line.
			line := OrderedCollection new ].
		line add: item ].
	items doWithIndex: [ :each :index |
		(each isFiller and: [ (self fits: each after: line before: (items allButFirst: index) within: aWidth) not ])
			ifTrue: [ postponed := each ]
			ifFalse: [ add value: each ] ].
	postponed ifNotNil: [
		line ifNotEmpty: [
			lines add: line.
			line := OrderedCollection new ].
		line add: postponed ].
	lines add: line.
	^ lines
]

{ #category : 'measure' }
WbFlexLayout >> measure: anItem width: exactWidth atMost: maximumWidth height: exactHeight [
	"Measure an item with an exact width, a maximum width or neither (both nil), and with an exact height or its natural one (nil)."

	| widthSpec heightSpec |
	widthSpec := exactWidth
		ifNotNil: [ BlMeasurementSpec exact: exactWidth ]
		ifNil: [
			maximumWidth
				ifNil: [ BlMeasurementSpec unspecified ]
				ifNotNil: [ BlMeasurementSpec atMost: maximumWidth ] ].
	heightSpec := exactHeight
		ifNil: [ BlMeasurementSpec unspecified ]
		ifNotNil: [ BlMeasurementSpec exact: exactHeight ].
	anItem measure: (BlExtentMeasurementSpec widthSpec: widthSpec heightSpec: heightSpec)
]

{ #category : 'measure' }
WbFlexLayout >> measure: anElement with: anExtentSpec [

	| items inner lines width y |
	positions := IdentityDictionary new.
	items := OrderedCollection new.
	self measuredChildren: anElement do: [ :each | items add: each ].
	inner := anExtentSpec widthSpec isUnspecified ifFalse: [ anExtentSpec widthSpec size - anElement padding width max: 0 ].
	items do: [ :each | self measureNaturally: each within: inner ].
	lines := self linesOf: items within: inner.
	lines do: [ :each | self resolveWidthsOf: each within: inner ].
	width := self
		sizeFor: anExtentSpec widthSpec
		content: (lines inject: 0 into: [ :max :each | max max: (self widthOf: each) ]) + anElement padding width.
	y := anElement padding top.
	lines do: [ :each |
		y := y + (self alignVertically: each at: y) + rowGap.
		self positionHorizontally: each from: anElement padding left within: width - anElement padding width ].
	lines ifNotEmpty: [ y := y - rowGap ].
	anElement measuredExtent: width @ (self sizeFor: anExtentSpec heightSpec content: y + anElement padding bottom).
	self measureIgnored: anElement with: anExtentSpec
]

{ #category : 'measure' }
WbFlexLayout >> measureNaturally: anItem within: aWidth [
	"Give an item the fraction of the width that it asks for, or else the width of its contents, limited to the width available."

	(aWidth notNil and: [ anItem basisFraction notNil ]) ifTrue: [
		^ self measure: anItem width: (aWidth * anItem basisFraction) floor atMost: nil height: nil ].
	self measure: anItem width: nil atMost: aWidth height: nil
]

{ #category : 'measure' }
WbFlexLayout >> positionHorizontally: aLine from: left within: aWidth [
	"Set the horizontal position of the items of a line, distributing the free space."

	| free x between pushed |
	free := aWidth - (self widthOf: aLine) max: 0.
	x := left.
	between := gap.
	pushed := aLine findFirst: [ :each | each isPushed ].
	pushed = 0 ifTrue: [
		justify = #center ifTrue: [ x := x + (free / 2) ].
		justify = #end ifTrue: [ x := x + free ].
		(justify = #spaceBetween and: [ aLine size > 1 ]) ifTrue: [ between := between + (free / (aLine size - 1)) ].
		justify = #spaceAround ifTrue: [
			between := between + (free / aLine size).
			x := x + (free / aLine size / 2) ] ].
	aLine doWithIndex: [ :each :index |
		index = pushed ifTrue: [ x := x + free ].
		positions at: each put: x @ (positions at: each) y.
		x := x + each measuredWidth + between ]
]

{ #category : 'measure' }
WbFlexLayout >> resolveWidthsOf: aLine within: aWidth [
	"Shrink the items of a line that is too wide, or let the items that want to grow share the free space. A line that is too wide by less than a pixel is left alone: that is rounding, and shrinking would clip text."

	| gaps total free grow |
	aWidth ifNil: [ ^ self ].
	gaps := gap * (aLine size - 1).
	total := aLine inject: 0 into: [ :sum :each | sum + each measuredWidth ].
	free := aWidth - gaps - total.
	free < -1 ifTrue: [ ^ self shrink: aLine within: (aWidth - gaps max: 0) ].
	grow := aLine inject: 0 into: [ :sum :each | sum + each flexGrow ].
	(free > 0 and: [ grow > 0 ]) ifFalse: [ ^ self ].
	aLine do: [ :each |
		each flexGrow > 0 ifTrue: [
			self measure: each width: each measuredWidth + (free * each flexGrow / grow) atMost: nil height: nil ] ]
]

{ #category : 'accessing' }
WbFlexLayout >> rowGap: anObject [

	rowGap := anObject
]

{ #category : 'measure' }
WbFlexLayout >> shrink: aLine within: aWidth [
	"Make the items of a line fit by limiting the widest ones to a common width. Narrow items, which are often labels that cannot wrap, keep their width."

	| limit |
	limit := (self limitFor: (aLine collect: [ :each | each measuredWidth ]) within: aWidth) floor.
	aLine do: [ :each |
		each measuredWidth > limit ifTrue: [ self measure: each width: limit atMost: nil height: nil ] ]
]

{ #category : 'measure' }
WbFlexLayout >> sizeFor: aMeasurementSpec content: aNumber [

	aMeasurementSpec isExact ifTrue: [ ^ aMeasurementSpec size ].
	aMeasurementSpec isAtMost ifTrue: [ ^ aNumber min: aMeasurementSpec size ].
	^ aNumber
]

{ #category : 'measure' }
WbFlexLayout >> widthOf: aLine [
	"Answer the width of the items of a line and the gaps between them."

	^ (aLine inject: 0 into: [ :sum :each | sum + each measuredWidth ]) + (gap * (aLine size - 1 max: 0))
]

{ #category : 'accessing' }
WbFlexLayout >> wrap: anObject [

	wrap := anObject
]
