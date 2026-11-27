"
I turn a WbDocument into a tree of Bloc elements.

Block-level elements become BlElements with a vertical linear layout. Runs of inline content become a BlElement with a horizontal BlFlowLayout holding one BlTextElement per word, so that Bloc does the line breaking. Form controls become Toplo widgets.

My browser (optional) is told about link clicks, form submissions and images to load.

	(WbRenderer new render: (WbHtmlParser parse: '<h1>Hello</h1><p>World')) openInSpace
"
Class {
	#name : 'WbRenderer',
	#superclass : 'Object',
	#instVars : [
		'browser',
		'baseUrl',
		'styleSheet',
		'pageBackground',
		'pageBlock',
		'currentBlock',
		'currentFlow',
		'breakPending',
		'lastWord',
		'lastWordString',
		'lastWordStyle',
		'containingBlock',
		'controls',
		'margins',
		'columnWeights',
		'fonts'
	],
	#category : 'WbBrowser-Rendering',
	#package : 'WbBrowser',
	#tag : 'Rendering'
}

{ #category : 'instance creation' }
WbRenderer class >> browser: aBrowser baseUrl: aUrl [

	^ self new
		browser: aBrowser;
		baseUrl: aUrl;
		yourself
]

{ #category : 'constants' }
WbRenderer class >> defaultExtents [
	"The extents of the unsupported elements that have a size of their own when none is specified. The others (math) are part of the text, and get a placeholder that is just large enough for its label."

	^ Dictionary new
		at: 'audio' put: 300 @ 54;
		at: 'svg' put: 300 @ 150;
		at: 'iframe' put: 300 @ 150;
		at: 'object' put: 300 @ 150;
		at: 'embed' put: 300 @ 150;
		at: 'video' put: 300 @ 150;
		at: 'canvas' put: 300 @ 150;
		at: 'applet' put: 300 @ 150;
		at: 'frameset' put: 300 @ 150;
		yourself
]

{ #category : 'constants' }
WbRenderer class >> displayRenderers [

	^ Dictionary new
		at: #block put: #renderBlock:style:;
		at: #flex put: #renderFlex:style:;
		at: #table put: #renderTable:style:;
		at: #tableRow put: #renderTableRow:style:;
		at: #tableCell put: #renderTableCell:style:;
		at: #listItem put: #renderListItem:style:;
		at: #inline put: #renderInline:style:;
		yourself
]

{ #category : 'constants' }
WbRenderer class >> floatContainers [
	"The display types of the elements among whose children floats are looked for."

	^ #( #block #flex #listItem #tableCell )
]

{ #category : 'constants' }
WbRenderer class >> monospaceFontName [

	^ 'Source Code Pro'
]

{ #category : 'constants' }
WbRenderer class >> tagRenderers [
	"Tags that are not rendered according to their display type alone."

	| renderers |
	renderers := Dictionary new
		at: 'br' put: #renderBreak:style:;
		at: 'hr' put: #renderRule:style:;
		at: 'img' put: #renderImage:style:;
		at: 'input' put: #renderInput:style:;
		at: 'button' put: #renderButton:style:;
		at: 'textarea' put: #renderTextArea:style:;
		at: 'select' put: #renderSelect:style:;
		yourself.
	WbStyle unsupportedTags do: [ :each | renderers at: each put: #renderUnsupported:style: ].
	^ renderers
]

{ #category : 'constants' }
WbRenderer class >> underlineThickness [
	"BlTextDecorationAttribute>>#aeDrawAboveOn:span: draws an underline of height 2 + thickness, so keep the thickness (which must be positive) negligible."

	^ 0.01
]

{ #category : 'rendering - blocks' }
WbRenderer >> addBlock: aContainer content: aContentElement style: aStyle during: aBlock [
	"Add aContainer to the current block and evaluate aBlock with aContentElement as the current block. The block of a positioned element is the containing block of what is absolutely positioned inside it."

	| outer outerContainingBlock |
	self closeFlow.
	aContainer margin: (BlInsets
		top: (self topMarginFor: aStyle)
		right: aStyle marginRight
		bottom: aStyle marginBottom
		left: aStyle marginLeft).
	self applyPaddingAndBordersOf: aStyle to: aContainer content: aContentElement.
	aStyle background ifNotNil: [ :aColor | aContainer background: aColor ].
	self applyWidthOf: aStyle to: aContainer.
	currentBlock addChild: aContainer.
	outer := currentBlock.
	outerContainingBlock := containingBlock.
	currentBlock := aContentElement.
	aStyle isPositioned ifTrue: [ containingBlock := aContainer ].
	aBlock value.
	self closeFlow.
	currentBlock := outer.
	containingBlock := outerContainingBlock.
	margins at: outer put: aStyle marginBottom
]

{ #category : 'rendering - images' }
WbRenderer >> addBlockImage: anImageElement style: aStyle [
	"Add an image that is a block: a block with a line holding only the image. The margins, padding and borders are those of the block; with automatic margins on both sides the image is centred."

	| block lineStyle |
	block := self newBlock.
	lineStyle := aStyle copy.
	lineStyle textAlign: (aStyle isCentered
		ifTrue: [ #center ]
		ifFalse: [ #left ]).
	self
		addBlock: block
		content: block
		style: aStyle
		during: [ self addInline: anImageElement style: lineStyle ]
]

{ #category : 'rendering - blocks' }
WbRenderer >> addBordersOf: aStyle to: aContainer [
	"Borders are strips along the edges of the container, which can differ per side. A border that is the same all around a box with rounded corners is a Bloc border instead, so that it follows the corners."

	(aStyle hasRoundedCorners and: [ aStyle uniformBorder notNil ]) ifTrue: [
		^ aContainer border: (BlBorder paint: aStyle uniformBorder key width: aStyle uniformBorder value) ].
	1 to: 4 do: [ :side |
		(aStyle borderColorAt: side) ifNotNil: [ :aColor |
			aContainer addChild: (self newBorderAt: side width: (aStyle borderWidthAt: side) color: aColor) ] ]
]

{ #category : 'rendering - forms' }
WbRenderer >> addButtonFor: aNode label: aString style: aStyle [

	| button |
	button := ToButton new.
	button labelText: aString.
	button margin: (BlInsets all: 2).
	(aNode attributeAt: 'type' ifAbsent: [ 'submit' ]) asLowercase = 'submit' ifTrue: [
		button clickAction: [ self submitFormOf: aNode ] ].
	self addInline: button style: aStyle
]

{ #category : 'rendering - forms' }
WbRenderer >> addCheckboxFor: aNode style: aStyle [

	| checkbox |
	checkbox := ToCheckbox new.
	checkbox checked: (aNode hasAttribute: 'checked').
	controls at: aNode put: [
		checkbox isChecked
			ifTrue: [ aNode attributeAt: 'value' ifAbsent: [ 'on' ] ]
			ifFalse: [ nil ] ].
	self addInline: checkbox style: aStyle
]

{ #category : 'rendering - inline' }
WbRenderer >> addInline: anElement style: aStyle [

	| flow |
	flow := self ensureFlowFor: aStyle.
	breakPending ifTrue: [
		anElement constraintsDo: [ :constraints | constraints flow newLine: true ].
		breakPending := false ].
	flow addChild: anElement.
	lastWord := nil
]

{ #category : 'rendering - forms' }
WbRenderer >> addTextFieldFor: aNode style: aStyle [

	| field |
	field := ToTextField new.
	field withSaveCapability.
	field text: (aNode attributeAt: 'value' ifAbsent: [ String new ]).
	(aNode attributeAt: 'placeholder') ifNotNil: [ :placeholder | field placeholderString: placeholder ].
	field margin: (BlInsets all: 2).
	field constraintsDo: [ :constraints |
		constraints horizontal exact: 220.
		constraints vertical fitContent ].
	field whenSaveRequestedDo: [ :event | self submitFormOf: aNode ].
	controls at: aNode put: [ field text asString ].
	self addInline: field style: aStyle
]

{ #category : 'rendering - text' }
WbRenderer >> addWord: aString space: aBoolean style: aStyle [

	| string element |
	string := aBoolean
		ifTrue: [ aString , ' ' ]
		ifFalse: [ aString ].
	element := self newTextElement: string style: aStyle.
	self addInline: element style: aStyle.
	lastWord := element.
	lastWordString := string.
	lastWordStyle := aStyle
]

{ #category : 'rendering - text' }
WbRenderer >> appendSpaceWithStyle: aStyle [
	"Whitespace was met between two inline nodes: make sure the previous word is followed by a space. The space only becomes part of that word when it has the same style, so that the underline of a link does not extend."

	(currentFlow isNil or: [ currentFlow children isEmpty or: [ breakPending ] ]) ifTrue: [ ^ self ].
	(lastWord isNil or: [ lastWordStyle ~~ aStyle ]) ifTrue: [
		(lastWord notNil and: [ lastWordString last = Character space ]) ifTrue: [ ^ self ].
		^ self addWord: String new space: true style: aStyle ].
	lastWordString last = Character space ifTrue: [ ^ self ].
	lastWordString := lastWordString , ' '.
	lastWord text: (self textFor: lastWordString style: lastWordStyle)
]

{ #category : 'rendering - blocks' }
WbRenderer >> applyCornersOf: aStyle to: aContainer [
	"Rounded corners are a matter of geometry in Bloc: the background and the border of the element follow it."

	| radii |
	aStyle hasRoundedCorners ifFalse: [ ^ self ].
	radii := aStyle borderRadii.
	aContainer geometry: (BlRoundedRectangleGeometry cornerRadii: (BlCornerRadii new
		topLeft: radii first;
		topRight: radii second;
		bottomRight: radii third;
		bottomLeft: radii fourth;
		yourself))
]

{ #category : 'rendering - blocks' }
WbRenderer >> applyHeightOf: aStyle to: aContainer [
	"A block with a height does not grow with its contents. They show outside it, unless its overflow is hidden."

	| extra |
	extra := aStyle borderBox
		ifTrue: [ 0 ]
		ifFalse: [ aStyle paddingTop + aStyle paddingBottom + (aStyle borderWidthAt: 1) + (aStyle borderWidthAt: 3) ].
	aStyle minHeight ifNotNil: [ :minimum | aContainer minimumHeight: minimum + extra ].
	aStyle height ifNotNil: [ :fixed |
		aContainer fixedHeight: fixed + extra.
		aContainer clipChildren: aStyle overflowHidden ]
]

{ #category : 'rendering - images' }
WbRenderer >> applyMarginsOf: aStyle toImage: anImageElement [
	"Images have margins, which can be negative: the image then sticks out of its line, which must not clip it."

	| margins |
	margins := aStyle margins.
	(margins allSatisfy: [ :each | each = 0 ]) ifTrue: [ ^ self ].
	anImageElement margin: (self insetsFrom: margins).
	(margins anySatisfy: [ :each | each < 0 ]) ifTrue: [ anImageElement parent clipChildren: false ]
]

{ #category : 'rendering - blocks' }
WbRenderer >> applyPaddingAndBordersOf: aStyle to: aContainer content: aContentElement [
	"The container makes room for its borders with padding (also for transparent borders). The padding of the style is for the content element, which is usually the container itself."

	| borders padding |
	borders := (1 to: 4) collect: [ :each | aStyle borderWidthAt: each ].
	padding := { aStyle paddingTop. aStyle paddingRight. aStyle paddingBottom. aStyle paddingLeft }.
	aContainer == aContentElement
		ifTrue: [ padding := padding + borders ]
		ifFalse: [ (borders anySatisfy: [ :each | each > 0 ]) ifTrue: [ aContainer padding: (self insetsFrom: borders) ] ].
	(padding anySatisfy: [ :each | each > 0 ]) ifTrue: [ aContentElement padding: (self insetsFrom: padding) ].
	self applyCornersOf: aStyle to: aContainer.
	self addBordersOf: aStyle to: aContainer
]

{ #category : 'rendering - blocks' }
WbRenderer >> applyWidthOf: aStyle to: aContainer [
	"Blocks take all the width available, or the fraction of it that their width asks for, up to their width and max-width in pixels. With automatic margins on both sides, they are centered. Their height is that of their contents, unless they have a height of their own."

	| extra |
	(#( #block #flex #listItem ) includes: aStyle display) ifFalse: [ ^ self ].
	extra := aStyle borderBox
		ifTrue: [ 0 ]
		ifFalse: [ aStyle paddingLeft + aStyle paddingRight + (aStyle borderWidthAt: 4) + (aStyle borderWidthAt: 2) ].
	aStyle widthFraction ifNotNil: [ :fraction | aContainer widthFraction: fraction ].
	aStyle width ifNotNil: [ :width | aContainer fixedWidth: width + extra ].
	aStyle maxWidth ifNotNil: [ :width | aContainer maximumWidth: width + extra ].
	aStyle isCentered ifTrue: [ aContainer centered: true ].
	self applyHeightOf: aStyle to: aContainer
]

{ #category : 'accessing' }
WbRenderer >> baseUrl: aUrl [

	baseUrl := aUrl ifNotNil: [ aUrl asZnUrl ]
]

{ #category : 'accessing' }
WbRenderer >> browser: aBrowser [

	browser := aBrowser
]

{ #category : 'rendering - tables' }
WbRenderer >> cellsOf: aRow [

	^ aRow children select: [ :each | each isElement and: [ #( 'td' 'th' ) includes: each tag ] ]
]

{ #category : 'rendering - inline' }
WbRenderer >> closeFlow [

	currentFlow := lastWord := nil.
	breakPending := false
]

{ #category : 'rendering - tables' }
WbRenderer >> computeColumnWeightsOf: aTable [
	"There is no real table layout algorithm: the relative width of a column is estimated from the amount of text in its widest cell."

	| weights rows |
	weights := OrderedCollection new.
	rows := (aTable elementsNamed: 'tr') select: [ :each | (each ancestorNamed: 'table') == aTable ].
	rows do: [ :row |
		| column |
		column := 1.
		(self cellsOf: row) do: [ :cell |
			| span |
			span := self spanOf: cell.
			[ weights size < (column + span - 1) ] whileTrue: [ weights add: 1 ].
			span = 1 ifTrue: [ weights at: column put: ((weights at: column) max: (self contentWeightOf: cell)) ].
			column := column + span ] ].
	^ weights
]

{ #category : 'rendering - tables' }
WbRenderer >> contentWeightOf: aCell [

	| weight |
	weight := aCell textContent substrings inject: 0 into: [ :sum :each | sum + each size + 1 ].
	(aCell elementsNamed: 'img') do: [ :each |
		(self pixelsFrom: (each attributeAt: 'width')) ifNotNil: [ :width | weight := weight max: width / 8 ] ].
	^ weight min: 80 max: 2
]

{ #category : 'rendering - inline' }
WbRenderer >> ensureFlowFor: aStyle [
	"Answer the element collecting the inline content of the current block."

	| layout |
	currentFlow ifNotNil: [ ^ currentFlow ].
	layout := BlFlowLayout horizontal.
	aStyle textAlign = #center ifTrue: [ layout alignTopCenter ].
	aStyle textAlign = #right ifTrue: [ layout alignTopRight ].
	currentFlow := BlElement new
		layout: layout;
		constraintsDo: [ :constraints |
			constraints horizontal matchParent.
			constraints vertical fitContent ];
		clipChildren: false;
		yourself.
	currentBlock addChild: currentFlow.
	margins at: currentBlock put: 0.
	^ currentFlow
]

{ #category : 'rendering' }
WbRenderer >> entriesFor: anElement style: aStyle [
	"Answer an association for each child to render: the node and its computed style, which is nil for text. Hidden elements are left out."

	| entries |
	entries := OrderedCollection new: anElement children size.
	anElement children do: [ :each |
		each isText
			ifTrue: [ entries add: each -> nil ]
			ifFalse: [
				| style |
				style := aStyle childStyleFor: each sheet: styleSheet.
				style isHidden ifFalse: [ entries add: each -> style ] ] ].
	^ entries
]

{ #category : 'rendering - images' }
WbRenderer >> extentFor: aForm width: width height: height [
	"Answer the extent at which to display aForm, given the optional width and height attributes. The aspect ratio is kept when only one of them is given; very wide images are scaled down."

	| extent |
	extent := aForm extent.
	(width notNil and: [ height notNil ]) ifTrue: [ extent := width @ height ].
	(width notNil and: [ height isNil ]) ifTrue: [ extent := width @ (aForm height * width / (aForm width max: 1)) ].
	(width isNil and: [ height notNil ]) ifTrue: [ extent := aForm width * height / (aForm height max: 1) @ height ].
	extent x > 1000 ifTrue: [ extent := extent * (1000 / extent x) ].
	^ extent rounded max: 1 @ 1
]

{ #category : 'rendering - floats' }
WbRenderer >> floatItemFor: anAssociation [
	"Answer the item for a floated element, or nil when it has no content."

	^ self itemFor: anAssociation key style: anAssociation value
]

{ #category : 'rendering - text' }
WbRenderer >> fontFor: aStyle [
	"Answer the family, weight and italic flag of the face to draw text in with aStyle (see WbFonts class>>#fontFor:weight:italic:). They are cached, there being few combinations in a page."

	| key |
	fonts ifNil: [ fonts := Dictionary new ].
	key := { aStyle fontFamilies. aStyle fontWeight. aStyle italic }.
	^ fonts at: key ifAbsentPut: [
		WbFonts
			fontFor: aStyle fontFamilies
			weight: aStyle fontWeight
			italic: aStyle italic ]
]

{ #category : 'initialization' }
WbRenderer >> initialize [

	super initialize.
	controls := IdentityDictionary new.
	margins := IdentityDictionary new.
	columnWeights := IdentityDictionary new.
	breakPending := false
]

{ #category : 'rendering - blocks' }
WbRenderer >> insetsFrom: anArray [
	"Answer the insets for an array with a top, right, bottom and left value."

	^ BlInsets
		top: anArray first
		right: anArray second
		bottom: anArray third
		left: anArray fourth
]

{ #category : 'rendering - floats' }
WbRenderer >> isFloat: anAssociation [

	^ anAssociation value notNil and: [ anAssociation value isFloating ]
]

{ #category : 'rendering - flex' }
WbRenderer >> itemDuring: aBlock [
	"Answer a new block holding what aBlock renders, to serve as the item of a flex container or of a row of floats, or nil when nothing is rendered."

	| outer item |
	self closeFlow.
	outer := currentBlock.
	item := self newBlock.
	currentBlock := item.
	aBlock value.
	self closeFlow.
	currentBlock := outer.
	^ item hasChildren
		ifTrue: [ item ]
		ifFalse: [ nil ]
]

{ #category : 'rendering - flex' }
WbRenderer >> itemFor: aNode style: aStyle [
	"Answer the item for an element that is a flex item or a float, or nil when it has no content. Such elements are blocks, so that their padding and background show. A percentage width is for the item to take, not for the box inside it."

	| fraction item |
	aStyle isInline ifTrue: [ aStyle display: #block ].
	fraction := aStyle widthFraction.
	aStyle widthFraction: nil.
	item := self itemDuring: [ self renderElement: aNode style: aStyle ].
	item ifNotNil: [ item basisFraction: fraction ].
	^ item
]

{ #category : 'links' }
WbRenderer >> makeLink: anElement to: aReference [

	| target |
	browser ifNil: [ ^ self ].
	target := (self resolve: aReference) ifNil: [ ^ self ].
	anElement mouseCursor: Cursor webLink.
	anElement addEventHandlerOn: BlClickEvent do: [ :event |
		event consume.
		browser navigateTo: target ].
	anElement addEventHandlerOn: BlMouseEnterEvent do: [ :event | browser showStatus: target asString ].
	anElement addEventHandlerOn: BlMouseLeaveEvent do: [ :event | browser showStatus: String new ]
]

{ #category : 'rendering - blocks' }
WbRenderer >> markerFor: aListItem [

	| list items start |
	list := aListItem parent.
	(list isNil or: [ list tag ~= 'ol' ]) ifTrue: [ ^ (Character value: 8226) asString ].
	items := list children select: [ :each | each isElement and: [ each tag = 'li' ] ].
	start := ((list attributeAt: 'start') ifNotNil: [ :value | WbStyle numberFrom: value ]) ifNil: [ 1 ].
	^ (start - 1 + (items indexOf: aListItem)) printString , '.'
]

{ #category : 'rendering - blocks' }
WbRenderer >> newBlock [

	^ WbBlockElement new
		layout: WbBlockLayout new;
		constraintsDo: [ :constraints |
			constraints horizontal matchParent.
			constraints vertical fitContent ];
		yourself
]

{ #category : 'rendering - blocks' }
WbRenderer >> newBorderAt: aSide width: aNumber color: aColor [
	"Answer an element that shows as the border on a side of the element it is added to: 1 is the top, 2 the right, 3 the bottom and 4 the left. It is not part of the layout of that element."

	^ BlElement new
		background: aColor;
		constraintsDo: [ :constraints |
			constraints ignoreByLayout.
			aSide odd
				ifTrue: [
					constraints horizontal matchParent.
					constraints vertical exact: aNumber.
					aSide = 1
						ifTrue: [ constraints ignored vertical alignTop ]
						ifFalse: [ constraints ignored vertical alignBottom ] ]
				ifFalse: [
					constraints horizontal exact: aNumber.
					constraints vertical matchParent.
					aSide = 4
						ifTrue: [ constraints ignored horizontal alignLeft ]
						ifFalse: [ constraints ignored horizontal alignRight ] ] ];
		yourself
]

{ #category : 'rendering - blocks' }
WbRenderer >> newMarkerFor: aListItem style: aStyle [
	"Answer the element with the marker of a list item. It is 40 pixels wide, with the marker at its right, and it is placed just outside the block of the item, which does not take it into account in its layout."

	| marker |
	marker := self
		newTextElement: (self markerFor: aListItem)
		style: (aStyle copy
			href: nil;
			underline: false;
			background: nil;
			yourself).
	^ BlElement new
		layout: BlLinearLayout horizontal alignCenterRight;
		padding: (BlInsets right: 8);
		margin: (BlInsets top: aStyle paddingTop + (aStyle borderWidthAt: 1) left: -40);
		constraintsDo: [ :constraints |
			constraints ignoreByLayout.
			constraints ignored horizontal alignLeft.
			constraints ignored vertical alignTop.
			constraints horizontal exact: 40.
			constraints vertical fitContent ];
		addChild: marker;
		yourself
]

{ #category : 'rendering - blocks' }
WbRenderer >> newRow [

	^ WbBlockElement new
		layout: BlLinearLayout horizontal;
		constraintsDo: [ :constraints |
			constraints horizontal matchParent.
			constraints vertical fitContent ];
		yourself
]

{ #category : 'rendering - text' }
WbRenderer >> newTextElement: aString style: aStyle [

	| element |
	element := WbTextElement new.
	element editorMeasurement.
	element lineHeight: aStyle lineHeight.
	element text: (self textFor: aString style: aStyle).
	element constraintsDo: [ :constraints | constraints flow vertical alignBottom ].
	aStyle background ifNotNil: [ :aColor | element background: aColor ].
	aStyle href ifNotNil: [ :href | self makeLink: element to: href ].
	^ element
]

{ #category : 'accessing' }
WbRenderer >> pageBackground [
	"Answer the background color of the body or html element of the document I rendered, or nil."

	^ pageBackground
]

{ #category : 'rendering - images' }
WbRenderer >> pixelsFrom: aString [
	"Answer the number of pixels of a width or height attribute, or nil when absent or relative."

	(aString isNil or: [ aString includes: $% ]) ifTrue: [ ^ nil ].
	^ WbStyle numberFrom: aString
]

{ #category : 'rendering' }
WbRenderer >> render: aDocument [
	"Answer a Bloc element displaying aDocument. A document with a body gets its margin from the style of the body."

	pageBlock := self newBlock.
	(aDocument firstElementNamed: 'body') ifNil: [ pageBlock padding: (BlInsets all: 8) ].
	currentBlock := containingBlock := pageBlock.
	self renderChildrenOf: aDocument style: WbStyle new.
	self closeFlow.
	^ pageBlock
]

{ #category : 'rendering - positioning' }
WbRenderer >> renderAbsolute: anElement style: aStyle [
	"Render an absolutely positioned element into a block of its own and hand that to its containing block: the block of the nearest positioned ancestor, or else the page. The block being built and the line being filled are left as they are. A fixed element is positioned in the page and not in the window, so it scrolls along."

	| state box fraction |
	state := { currentBlock. currentFlow. breakPending. lastWord. lastWordString. lastWordStyle }.
	currentFlow := lastWord := nil.
	breakPending := false.
	box := self newBlock.
	currentBlock := box.
	aStyle isInline ifTrue: [ aStyle display: #block ].
	fraction := aStyle widthFraction.
	aStyle widthFraction: nil.
	self renderInFlow: anElement style: aStyle.
	currentBlock := state first.
	currentFlow := state second.
	breakPending := state third.
	lastWord := state fourth.
	lastWordString := state fifth.
	lastWordStyle := state sixth.
	box hasChildren ifFalse: [ ^ self ].
	box
		basisFraction: fraction;
		offsets: aStyle offsets.
	(aStyle position = #fixed
		ifTrue: [ pageBlock ]
		ifFalse: [ containingBlock ]) addAbsolute: box
]

{ #category : 'rendering - blocks' }
WbRenderer >> renderBlock: aNode style: aStyle [

	| block |
	(#( 'html' 'body' ) includes: aNode tag) ifTrue: [
		aStyle background ifNotNil: [ :aColor | pageBackground := aColor ] ].
	block := self newBlock.
	self
		addBlock: block
		content: block
		style: aStyle
		during: [ self renderChildrenOf: aNode style: aStyle ]
]

{ #category : 'rendering - inline' }
WbRenderer >> renderBreak: aNode style: aStyle [
	"A line break. The next inline element starts a new line; two breaks in a row need something to make the empty line."

	(breakPending or: [ currentFlow isNil or: [ currentFlow children isEmpty ] ]) ifTrue: [
		self addInline: (self newTextElement: ' ' style: aStyle) style: aStyle ].
	breakPending := true.
	lastWord := nil
]

{ #category : 'rendering - forms' }
WbRenderer >> renderButton: aNode style: aStyle [

	self addButtonFor: aNode label: aNode textContent trimBoth style: aStyle
]

{ #category : 'rendering' }
WbRenderer >> renderChildrenOf: anElement style: aStyle [
	"Render the children of an element with the given computed style. The styles of the children are computed first, to find out whether there are floats among them."

	| entries |
	entries := self entriesFor: anElement style: aStyle.
	((self class floatContainers includes: aStyle display) and: [ entries anySatisfy: [ :each | self isFloat: each ] ])
		ifTrue: [ self renderWithFloats: entries style: aStyle ]
		ifFalse: [ entries do: [ :each | self renderEntry: each style: aStyle ] ]
]

{ #category : 'rendering' }
WbRenderer >> renderElement: anElement style: aStyle [
	"Render an element, given its own computed style. Absolutely positioned elements are taken out of the flow."

	aStyle isAbsolute
		ifTrue: [ self renderAbsolute: anElement style: aStyle ]
		ifFalse: [ self renderInFlow: anElement style: aStyle ]
]

{ #category : 'rendering' }
WbRenderer >> renderEntry: anAssociation style: parentStyle [

	anAssociation value
		ifNil: [ self renderText: anAssociation key text style: parentStyle ]
		ifNotNil: [ :style | self renderElement: anAssociation key style: style ]
]

{ #category : 'rendering - flex' }
WbRenderer >> renderFlex: aNode style: aStyle [
	"A flex container with a row direction lays out its children horizontally, each in an item of its own. With a column direction it is rendered as a plain block."

	| container |
	aStyle isFlexRow ifFalse: [ ^ self renderBlock: aNode style: aStyle ].
	container := WbBlockElement new
		layout: (WbFlexLayout new
			gap: aStyle gap;
			rowGap: aStyle rowGap;
			wrap: aStyle flexWrap;
			justify: aStyle justifyContent;
			align: aStyle alignItems;
			yourself);
		constraintsDo: [ :constraints |
			constraints horizontal matchParent.
			constraints vertical fitContent ];
		yourself.
	self
		addBlock: container
		content: container
		style: aStyle
		during: [ aNode children do: [ :each | self renderFlexItem: each style: aStyle in: container ] ]
]

{ #category : 'rendering - flex' }
WbRenderer >> renderFlexItem: aNode style: parentStyle in: aContainer [
	"Render a child of a flex container into an item of its own, which is added to the container unless it stays empty."

	| style item |
	aNode isText
		ifTrue: [ item := self itemDuring: [ aNode text trimBoth ifNotEmpty: [ self renderText: aNode text style: parentStyle ] ] ]
		ifFalse: [
			style := parentStyle childStyleFor: aNode sheet: styleSheet.
			style isHidden ifTrue: [ ^ self ].
			item := self itemFor: aNode style: style ].
	item ifNil: [ ^ self ].
	style ifNotNil: [
		item flexGrow: style flexGrow.
		item pushed: (style marginLeftAuto and: [ style marginRightAuto not ]) ].
	(parentStyle alignItems = #stretch and: [ item childrenCount = 1 ]) ifTrue: [
		item children first constraintsDo: [ :constraints | constraints vertical matchParent ] ].
	aContainer addChild: item
]

{ #category : 'rendering - floats' }
WbRenderer >> renderFloatRow: entries style: parentStyle [
	"Floats are approximated by a wrapping row: the left floats, then one item with all that is not floated, then the right floats. Content does not flow around a float and under it, but stays in a column beside it."

	| row others rightItems |
	self closeFlow.
	row := WbBlockElement new
		layout: (WbFlexLayout new
			wrap: true;
			align: #start;
			yourself);
		constraintsDo: [ :constraints |
			constraints horizontal matchParent.
			constraints vertical fitContent ];
		yourself.
	entries do: [ :each |
		((self isFloat: each) and: [ each value float = #left ]) ifTrue: [ (self floatItemFor: each) ifNotNil: [ :item | row addChild: item ] ] ].
	others := entries reject: [ :each | self isFloat: each ].
	(self itemDuring: [ others do: [ :each | self renderEntry: each style: parentStyle ] ]) ifNotNil: [ :item |
		item
			filler: true;
			flexGrow: 1.
		row addChild: item ].
	rightItems := OrderedCollection new.
	entries reverseDo: [ :each |
		((self isFloat: each) and: [ each value float = #right ]) ifTrue: [ (self floatItemFor: each) ifNotNil: [ :item | rightItems add: item ] ] ].
	rightItems ifNotEmpty: [ rightItems first pushed: true ].
	row addChildren: rightItems.
	row hasChildren ifFalse: [ ^ self ].
	currentBlock addChild: row.
	margins at: currentBlock put: 0
]

{ #category : 'rendering - images' }
WbRenderer >> renderImage: aNode style: aStyle [
	"Add a placeholder and ask the browser to load the image. Without a browser, show the alternative text. The width and height of the style come before the attributes. An image with a block display (as with Bootstrap's img-responsive) is a block of its own, not part of a line."

	| source element width height |
	source := (aNode attributeAt: 'src' ifAbsent: [ String new ]) trimBoth.
	(browser isNil or: [ source isEmpty ]) ifTrue: [
		^ self renderText: (aNode attributeAt: 'alt' ifAbsent: [ String new ]) style: aStyle ].
	width := aStyle width ifNil: [ self pixelsFrom: (aNode attributeAt: 'width') ].
	height := aStyle height ifNil: [ self pixelsFrom: (aNode attributeAt: 'height') ].
	element := WbImageElement new.
	element wantedExtent: (width ifNil: [ 16 ]) @ (height ifNil: [ 16 ]).
	aStyle href ifNotNil: [ :href | self makeLink: element to: href ].
	aStyle isInline
		ifTrue: [
			self addInline: element style: aStyle.
			self applyMarginsOf: aStyle toImage: element ]
		ifFalse: [ self addBlockImage: element style: aStyle ].
	(self resolve: source) ifNotNil: [ :url |
		browser loadImage: url do: [ :form |
			self
				showImage: form
				in: element
				width: width
				height: height ] ]
]

{ #category : 'rendering' }
WbRenderer >> renderInFlow: anElement style: aStyle [

	| selector |
	selector := self class tagRenderers
		at: anElement tag
		ifAbsent: [ self class displayRenderers at: aStyle display ].
	self perform: selector with: anElement with: aStyle
]

{ #category : 'rendering - blocks' }
WbRenderer >> renderInline: aNode style: aStyle [

	self renderChildrenOf: aNode style: aStyle
]

{ #category : 'rendering - forms' }
WbRenderer >> renderInput: aNode style: aStyle [

	| type value |
	type := (aNode attributeAt: 'type' ifAbsent: [ 'text' ]) asLowercase.
	value := aNode attributeAt: 'value'.
	type = 'hidden' ifTrue: [ ^ controls at: aNode put: [ value ] ].
	(#( 'submit' 'button' 'reset' 'image' ) includes: type) ifTrue: [
		^ self addButtonFor: aNode label: (value ifNil: [ 'Submit' ]) style: aStyle ].
	(#( 'checkbox' 'radio' ) includes: type) ifTrue: [ ^ self addCheckboxFor: aNode style: aStyle ].
	self addTextFieldFor: aNode style: aStyle
]

{ #category : 'rendering - blocks' }
WbRenderer >> renderListItem: aNode style: aStyle [
	"A list item is a block with a marker outside it, to the left of its first line: in the padding of the list, in the margin of the item, or in the margin of the list. Neither the item nor the list may clip it. Without marker (list-style: none) it is a plain block."

	| block |
	aStyle listMarker ifFalse: [ ^ self renderBlock: aNode style: aStyle ].
	block := self newBlock.
	block clipChildren: false.
	currentBlock clipChildren: false.
	block addChild: (self newMarkerFor: aNode style: aStyle).
	self
		addBlock: block
		content: block
		style: aStyle
		during: [ self renderChildrenOf: aNode style: aStyle ]
]

{ #category : 'rendering - text' }
WbRenderer >> renderPreformatted: aString style: aStyle [
	"Whitespace is significant: one text element per line."

	| lines |
	lines := aString lines.
	(currentFlow isNil and: [ lines notEmpty and: [ lines first isEmpty ] ]) ifTrue: [ lines := lines allButFirst ].
	lines doWithIndex: [ :line :index |
		index > 1 ifTrue: [ self renderBreak: nil style: aStyle ].
		line ifNotEmpty: [
			self
				addWord: (line copyReplaceAll: String tab with: '    ')
				space: false
				style: aStyle ] ]
]

{ #category : 'rendering - blocks' }
WbRenderer >> renderRule: aNode style: aStyle [

	self closeFlow.
	currentBlock addChild: (BlElement new
		background: Color lightGray;
		margin: (BlInsets top: 8 bottom: 8);
		constraintsDo: [ :constraints |
			constraints horizontal matchParent.
			constraints vertical exact: 1 ];
		yourself).
	margins at: currentBlock put: 8
]

{ #category : 'rendering - forms' }
WbRenderer >> renderSelect: aNode style: aStyle [
	"Not a real drop-down yet: show the selected option only."

	| options selected |
	options := aNode elementsNamed: 'option'.
	options ifEmpty: [ ^ self ].
	selected := options
		detect: [ :each | each hasAttribute: 'selected' ]
		ifNone: [ options first ].
	controls at: aNode put: [ selected attributeAt: 'value' ifAbsent: [ selected textContent trimBoth ] ].
	self addWord: '[' , selected textContent trimBoth , ']' space: true style: aStyle
]

{ #category : 'rendering - tables' }
WbRenderer >> renderTable: aNode style: aStyle [

	self renderBlock: aNode style: aStyle
]

{ #category : 'rendering - tables' }
WbRenderer >> renderTableCell: aNode style: aStyle [

	| cell table |
	cell := self newBlock.
	cell constraintsDo: [ :constraints | constraints linear weight: (self weightOfCell: aNode) ].
	table := aNode ancestorNamed: 'table'.
	(table notNil and: [ (table attributeAt: 'border' ifAbsent: [ '0' ]) ~= '0' ]) ifTrue: [
		cell border: (BlBorder paint: Color lightGray width: 1) ].
	self
		addBlock: cell
		content: cell
		style: aStyle
		during: [ self renderChildrenOf: aNode style: aStyle ]
]

{ #category : 'rendering - tables' }
WbRenderer >> renderTableRow: aNode style: aStyle [
	"Cells add themselves to the row, which lays them out horizontally according to their weight."

	| row |
	row := self newRow.
	self
		addBlock: row
		content: row
		style: aStyle
		during: [ self renderChildrenOf: aNode style: aStyle ]
]

{ #category : 'rendering - text' }
WbRenderer >> renderText: aString style: aStyle [
	"Collapse whitespace and add one text element per word. A word followed by whitespace carries a trailing space, which disappears at the end of a line."

	| words |
	aString ifEmpty: [ ^ self ].
	aStyle pre ifTrue: [ ^ self renderPreformatted: aString style: aStyle ].
	aString first isSeparator ifTrue: [ self appendSpaceWithStyle: aStyle ].
	words := aString substrings.
	words doWithIndex: [ :word :index |
		self
			addWord: word
			space: (index < words size or: [ aString last isSeparator ])
			style: aStyle ]
]

{ #category : 'rendering - forms' }
WbRenderer >> renderTextArea: aNode style: aStyle [

	| area |
	area := ToAlbum new.
	area text: aNode textContent.
	area margin: (BlInsets all: 2).
	area border: (BlBorder paint: Color lightGray width: 1).
	area size: 320 @ 90.
	controls at: aNode put: [ area text asString ].
	self addInline: area style: aStyle
]

{ #category : 'rendering - unsupported' }
WbRenderer >> renderUnsupported: aNode style: aStyle [
	"Show a placeholder for an element that cannot be rendered. It stands for the element and everything in it: nothing inside is rendered, so placeholders are never nested. An element without any size is not shown at all."

	| default width height placeholder |
	default := self class defaultExtents at: aNode tag ifAbsent: [ nil ].
	width := (aStyle width ifNil: [ self pixelsFrom: (aNode attributeAt: 'width') ]) ifNil: [ default ifNotNil: [ default x ] ].
	height := (aStyle height ifNil: [ self pixelsFrom: (aNode attributeAt: 'height') ]) ifNil: [ default ifNotNil: [ default y ] ].
	placeholder := WbPlaceholderElement new.
	placeholder labelText: aNode tag , ' not supported yet'.
	(width notNil and: [ height notNil ]) ifTrue: [
		(width > 0 and: [ height > 0 ]) ifFalse: [ ^ self ].
		placeholder wantedExtent: width @ height ].
	self addInline: placeholder style: aStyle.
	self applyMarginsOf: aStyle toImage: placeholder
]

{ #category : 'rendering - floats' }
WbRenderer >> renderWithFloats: entries style: parentStyle [
	"Render children among which there are floats. What precedes the first float is rendered as usual. The float and all that follows it, up to the next element that clears floats, become one row; then the same goes for the rest."

	| first remaining end |
	first := entries findFirst: [ :each | self isFloat: each ].
	first = 0 ifTrue: [ ^ entries do: [ :each | self renderEntry: each style: parentStyle ] ].
	(entries first: first - 1) do: [ :each | self renderEntry: each style: parentStyle ].
	remaining := entries allButFirst: first - 1.
	end := remaining allButFirst findFirst: [ :each | each value notNil and: [ each value clear ] ].
	end = 0 ifTrue: [ ^ self renderFloatRow: remaining style: parentStyle ].
	self renderFloatRow: (remaining first: end) style: parentStyle.
	self renderWithFloats: (remaining allButFirst: end) style: parentStyle
]

{ #category : 'links' }
WbRenderer >> resolve: aReference [
	"Answer the absolute URL for a reference found in the document, or nil."

	^ [
		baseUrl
			ifNil: [ aReference trimBoth asZnUrl ]
			ifNotNil: [ baseUrl withRelativeReference: aReference trimBoth ] ]
		on: Error
		do: [ nil ]
]

{ #category : 'rendering - images' }
WbRenderer >> showImage: aForm in: anImageElement width: width height: height [

	anImageElement form: aForm extent: (self extentFor: aForm width: width height: height)
]

{ #category : 'rendering - tables' }
WbRenderer >> spanOf: aCell [

	^ (((aCell attributeAt: 'colspan') ifNotNil: [ :value | WbStyle numberFrom: value ]) ifNil: [ 1 ]) max: 1
]

{ #category : 'accessing' }
WbRenderer >> styleSheet: aStyleSheet [

	styleSheet := aStyleSheet
]

{ #category : 'rendering - forms' }
WbRenderer >> submitFormOf: aNode [
	"Collect the values of the controls of the form around aNode and hand them to the browser."

	| form fields |
	browser ifNil: [ ^ self ].
	form := (aNode ancestorNamed: 'form') ifNil: [ ^ self ].
	fields := OrderedCollection new.
	form allElementsDo: [ :each |
		(controls at: each ifAbsent: [ nil ]) ifNotNil: [ :getter |
			(each attributeAt: 'name') ifNotNil: [ :name |
				getter value ifNotNil: [ :value | fields add: name -> value ] ] ] ].
	((aNode attributeAt: 'name') notNil and: [ (controls includesKey: aNode) not ]) ifTrue: [
		fields add: (aNode attributeAt: 'name') -> (aNode attributeAt: 'value' ifAbsent: [ String new ]) ].
	(self resolve: (form attributeAt: 'action' ifAbsent: [ String new ])) ifNotNil: [ :url |
		browser
			submitFormTo: url
			method: (form attributeAt: 'method' ifAbsent: [ 'get' ]) asLowercase
			fields: fields ]
]

{ #category : 'rendering - text' }
WbRenderer >> textFor: aString style: aStyle [

	| text font |
	text := (self transform: aString style: aStyle) asRopedText.
	font := self fontFor: aStyle.
	text fontName: font first.
	text fontSize: aStyle fontSize.
	text weight: font second.
	font third ifTrue: [ text italic ].
	text foreground: aStyle color.
	aStyle underline ifTrue: [ text underlineColor: aStyle color thickness: self class underlineThickness ].
	aStyle strike ifTrue: [ text lineThroughDo: [ :decoration | decoration color: aStyle color ] ].
	^ text
]

{ #category : 'rendering - blocks' }
WbRenderer >> topMarginFor: aStyle [
	"Answer the top margin to give the block of an element, given the bottom margin of what precedes it in the current block. Adjacent margins collapse: of two positive margins only the larger counts. A negative margin is added to the other one."

	| previous |
	previous := margins at: currentBlock ifAbsent: [ 0 ].
	(aStyle marginTop < 0 or: [ previous < 0 ]) ifTrue: [ ^ aStyle marginTop ].
	^ aStyle marginTop - previous max: 0
]

{ #category : 'rendering - text' }
WbRenderer >> transform: aString style: aStyle [
	"Apply the text-transform property to a word."

	aStyle textTransform = #uppercase ifTrue: [ ^ aString asUppercase ].
	aStyle textTransform = #lowercase ifTrue: [ ^ aString asLowercase ].
	aStyle textTransform = #capitalize ifTrue: [ ^ aString capitalized ].
	^ aString
]

{ #category : 'rendering - tables' }
WbRenderer >> weightOfCell: aCell [
	"Answer the share of the width of its row that aCell gets: the sum of the weights of the columns it spans."

	| row table weights column |
	row := aCell parent.
	table := aCell ancestorNamed: 'table'.
	(table isNil or: [ row isNil or: [ row tag ~= 'tr' ] ]) ifTrue: [ ^ 1 ].
	weights := columnWeights at: table ifAbsentPut: [ self computeColumnWeightsOf: table ].
	column := 1.
	(self cellsOf: row) do: [ :each |
		each == aCell ifTrue: [
			^ (column to: column + (self spanOf: each) - 1)
				inject: 0
				into: [ :sum :index | sum + (weights at: index ifAbsent: [ 1 ]) ] ].
		column := column + (self spanOf: each) ].
	^ 1
]
