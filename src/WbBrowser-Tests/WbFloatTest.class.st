Class {
	#name : 'WbFloatTest',
	#superclass : 'TestCase',
	#category : 'WbBrowser-Tests',
	#package : 'WbBrowser-Tests'
}

{ #category : 'running' }
WbFloatTest >> columns [

	^ '<div class=col>a</div><div class=col>b</div><div class=col>c</div>'
]

{ #category : 'running' }
WbFloatTest >> itemsOf: html css: css [
	"Answer the bounds, in their row, of the items of the first row of the given source."

	^ ((self render: html css: css) children first children collect: [ :each | each bounds inParent asRectangle ]) asArray
]

{ #category : 'running' }
WbFloatTest >> render: html css: css [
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
WbFloatTest >> testBoxSizing [

	| root |
	root := self render: '<div class=a>x</div><div class=b>y</div>' css: 'div { width: 100px; padding: 0 10px } .b { box-sizing: border-box }'.
	self assert: root children first width equals: 120.
	self assert: root children second width equals: 100
]

{ #category : 'tests' }
WbFloatTest >> testClear [

	| root |
	root := self render: '<div class=l>a</div><div class=l>b</div><p class=c>below</p>' css: '.l { float: left; width: 100px } .c { clear: both }'.
	self assert: root children size equals: 2.
	self assert: root children first children size equals: 2.
	self assert: root children second bounds inParent top >= root children first bounds inParent bottom
]

{ #category : 'tests' }
WbFloatTest >> testContentBeforeAFloatStaysAbove [

	| root |
	root := self render: '<p>above</p><div class=l>a</div>' css: '.l { float: left; width: 100px }'.
	self assert: root children size equals: 2.
	self assert: root children second children size equals: 1.
	self assert: root children second bounds inParent top >= root children first bounds inParent bottom
]

{ #category : 'tests' }
WbFloatTest >> testContentGoesBelowWideFloats [
	"Content that does not fit beside the floats only gets the room they leave when that is at least a third of the width."

	| items text |
	text := '<p>' , ((1 to: 40) inject: String new into: [ :words :each | words , 'word ' ]) , '</p>'.
	items := self itemsOf: '<div class=l>a</div>' , text css: '.l { float: left; width: 80% }'.
	self assert: items second left equals: 0.
	self assert: items second top equals: items first bottom.
	self assert: items second width equals: 400.
	items := self itemsOf: '<div class=l>a</div>' , text css: '.l { float: left; width: 50% }'.
	self assert: items second left equals: 200.
	self assert: items second top equals: 0.
	self assert: items second width equals: 200
]

{ #category : 'tests' }
WbFloatTest >> testContentIsBesideFloats [

	| items |
	items := self itemsOf: '<div class=l>a</div><p>one</p><p>two</p><div class=r>b</div>' css: '.l { float: left; width: 100px } .r { float: right; width: 50px }'.
	self assert: (items collect: [ :each | each left ]) equals: #( 0 100 350 ).
	self assert: (items collect: [ :each | each width ]) equals: #( 100 250 50 )
]

{ #category : 'tests' }
WbFloatTest >> testFloatedInlineElementIsABlock [

	| items |
	items := self itemsOf: '<a href=x class=l>link</a><span class=l>span</span>' css: '.l { float: left; padding: 0 20px }'.
	self assert: items size equals: 2.
	self assert: items first width > 40
]

{ #category : 'tests' }
WbFloatTest >> testFloatsAreSideBySide [

	| items |
	items := self itemsOf: self columns css: '.col { float: left; width: 100px }'.
	self assert: (items collect: [ :each | each left ]) equals: #( 0 100 200 ).
	self assert: (items collect: [ :each | each top ]) equals: #( 0 0 0 )
]

{ #category : 'tests' }
WbFloatTest >> testFloatsWithoutWidthShrinkToFit [

	| items |
	items := self itemsOf: self columns css: '.col { float: left; padding: 0 10px }'.
	self assert: items size equals: 3.
	self assert: items first width < 40.
	self assert: items second left equals: items first right
]

{ #category : 'tests' }
WbFloatTest >> testFloatsWrap [

	| items |
	items := self itemsOf: self columns css: '.col { float: left; width: 50% }'.
	self assert: (items collect: [ :each | each left ]) equals: #( 0 200 0 ).
	self assert: items third top equals: items first bottom
]

{ #category : 'tests' }
WbFloatTest >> testHiddenFloatsGiveNoItem [

	self assert: (self itemsOf: '<div class=col>a</div> <div class=col hidden>b</div> ' css: '.col { float: left }') size equals: 1
]

{ #category : 'tests' }
WbFloatTest >> testPercentageWidthOfABlock [

	| root |
	root := self render: '<div class=a>x</div><div class=b><div class=a>y</div></div>' css: '.a { width: 50% } .b { width: 200px }'.
	self assert: root children first width equals: 200.
	self assert: root children second children first width equals: 100
]

{ #category : 'tests' }
WbFloatTest >> testPercentageWidthOfAFlexItem [

	| items |
	items := self itemsOf: '<nav><div class=a>x</div><div>y</div></nav>' css: 'nav { display: flex } .a { width: 25% }'.
	self assert: items first width equals: 100.
	self assert: items second left equals: 100
]

{ #category : 'tests' }
WbFloatTest >> testPercentageWidths [

	| items |
	items := self itemsOf: self columns css: '.col { float: left; width: 33.33333% }'.
	self assert: (items collect: [ :each | each left ]) equals: #( 0 133 266 ).
	self assert: (items collect: [ :each | each width ]) equals: #( 133 133 133 )
]

{ #category : 'tests' }
WbFloatTest >> testPercentageWidthsOfNestedFloats [

	| root inner |
	root := self render: '<div class=half><div class=half>a</div><div class=half>b</div></div>' css: '.half { float: left; width: 50% }'.
	inner := root children first children first children first children first children.
	self assert: (inner collect: [ :each | each width ]) asArray equals: #( 100 100 )
]

{ #category : 'tests' }
WbFloatTest >> testRightFloats [

	| items |
	items := self itemsOf: self columns css: '.col { float: right; width: 100px }'.
	self assert: items size equals: 3.
	self assert: items last right equals: 400.
	self assert: items first left equals: 100.
	items := self itemsOf: '<div class=l>a</div><div class=r>b</div>' css: '.l { float: left; width: 100px } .r { float: right; width: 100px }'.
	self assert: (items collect: [ :each | each left ]) equals: #( 0 300 )
]

{ #category : 'tests' }
WbFloatTest >> testWideRightFloatComesBeforeTheContent [
	"A right float that leaves no room for the content beside it is shown above that content, not below."

	| items text |
	text := '<p>' , ((1 to: 40) inject: String new into: [ :words :each | words , 'word ' ]) , '</p>'.
	items := self itemsOf: '<div class=r>a</div>' , text css: '.r { float: right; width: 80% }'.
	self assert: items size equals: 2.
	self assert: items first top > items second top.
	self assert: items second right equals: 400.
	self assert: items first width equals: 400
]
