Class {
	#name : 'WbFlexTest',
	#superclass : 'TestCase',
	#category : 'WbBrowser-Tests',
	#package : 'WbBrowser-Tests'
}

{ #category : 'running' }
WbFlexTest >> boxes [
	"Three items of 50, 100 and 50 pixels wide; the second one is twice as high as the others."

	^ '<nav><div class=a>x</div><div class=b>x<br>x</div><div class=c>x</div></nav>'
]

{ #category : 'running' }
WbFlexTest >> boxesCss [

	^ 'nav { display: flex } .a, .c { width: 50px } .b { width: 100px } '
]

{ #category : 'running' }
WbFlexTest >> itemsOf: html css: css [
	"Answer the bounds, in their container, of the items of the first element of the given source, rendered 400 pixels wide without body margin."

	| renderer root |
	renderer := WbRenderer new.
	renderer styleSheet: (WbCssParser parse: css).
	root := renderer render: (WbHtmlParser parse: html).
	root padding: BlInsets empty.
	root constraintsDo: [ :constraints | constraints horizontal exact: 400 ].
	root forceLayout.
	^ (root children first children collect: [ :each | each bounds inParent asRectangle ]) asArray
]

{ #category : 'tests' }
WbFlexTest >> testAlignItems [

	| items |
	items := self itemsOf: self boxes css: self boxesCss , 'nav { align-items: flex-end }'.
	self assert: items first bottom equals: items second bottom.
	self assert: items first top > 0.
	items := self itemsOf: self boxes css: self boxesCss , 'nav { align-items: center }'.
	self assert: items first top equals: items second height - items first height / 2
]

{ #category : 'tests' }
WbFlexTest >> testAutomaticLeftMarginPushesToTheEnd [

	self assert: ((self itemsOf: self boxes css: self boxesCss , '.b { margin-left: auto }') collect: [ :each | each left ]) equals: #( 0 250 350 )
]

{ #category : 'tests' }
WbFlexTest >> testColumnDirectionStacksItems [

	| items |
	items := self itemsOf: self boxes css: self boxesCss , 'nav { flex-direction: column }'.
	self assert: (items collect: [ :each | each left ]) equals: #( 0 0 0 ).
	self assert: items second top >= items first bottom
]

{ #category : 'tests' }
WbFlexTest >> testContainerPadding [

	| items |
	items := self itemsOf: self boxes css: self boxesCss , 'nav { padding: 7px 9px; justify-content: flex-end }'.
	self assert: items first top equals: 7.
	self assert: items last right equals: 391
]

{ #category : 'tests' }
WbFlexTest >> testFlexGrow [

	| items |
	items := self itemsOf: self boxes css: self boxesCss , '.b { flex: 1 }'.
	self assert: (items collect: [ :each | each width ]) equals: #( 50 300 50 ).
	items := self itemsOf: self boxes css: self boxesCss , '.a { flex-grow: 1 } .c { flex-grow: 3 }'.
	self assert: (items collect: [ :each | each width ]) equals: #( 100 100 200 )
]

{ #category : 'tests' }
WbFlexTest >> testGap [

	self assert: ((self itemsOf: self boxes css: self boxesCss , 'nav { gap: 10px }') collect: [ :each | each left ]) equals: #( 0 60 170 )
]

{ #category : 'tests' }
WbFlexTest >> testHiddenAndEmptyChildrenAreNotItems [

	self assert: (self itemsOf: '<nav> <b>a</b> <i hidden>b</i> <span class=x>c</span> <u>d</u> </nav>' css: 'nav { display: flex } .x { display: none }') size equals: 2
]

{ #category : 'tests' }
WbFlexTest >> testItemsAreSideBySide [

	| items |
	items := self itemsOf: self boxes css: self boxesCss.
	self assert: (items collect: [ :each | each left ]) equals: #( 0 50 150 ).
	self assert: (items collect: [ :each | each width ]) equals: #( 50 100 50 ).
	self assert: (items collect: [ :each | each top ]) equals: #( 0 0 0 )
]

{ #category : 'tests' }
WbFlexTest >> testItemsAreStretchedToTheHeightOfTheLine [

	| items |
	items := self itemsOf: self boxes css: self boxesCss.
	self assert: items first height equals: items second height.
	items := self itemsOf: self boxes css: self boxesCss , 'nav { align-items: flex-start }'.
	self assert: items first height < items second height
]

{ #category : 'tests' }
WbFlexTest >> testItemsShrinkWhenTheyDoNotFit [

	| items |
	items := self itemsOf: self boxes css: 'nav { display: flex } nav div { width: 300px }'.
	self assert: items size equals: 3.
	self assert: items last right <= 400.
	self assert: (items collect: [ :each | each top ]) equals: #( 0 0 0 )
]

{ #category : 'tests' }
WbFlexTest >> testJustifyContent [

	| lefts |
	lefts := [ :value | (self itemsOf: self boxes css: self boxesCss , 'nav { justify-content: ' , value , ' }') collect: [ :each | each left ] ].
	self assert: (lefts value: 'center') equals: #( 100 150 250 ).
	self assert: (lefts value: 'flex-end') equals: #( 200 250 350 ).
	self assert: (lefts value: 'space-between') equals: #( 0 150 350 ).
	self assert: (lefts value: 'space-evenly') first > 0
]

{ #category : 'tests' }
WbFlexTest >> testNarrowItemsDoNotShrink [

	| items |
	items := self itemsOf: self boxes css: self boxesCss , '.b { width: 500px }'.
	self assert: (items collect: [ :each | each width ]) equals: #( 50 300 50 )
]

{ #category : 'tests' }
WbFlexTest >> testNestedContainers [

	| items |
	items := self itemsOf: '<nav><div class=in><b>a</b><b>b</b></div><div class=in><b>c</b></div></nav>' css: 'nav, .in { display: flex } nav { justify-content: space-between }'.
	self assert: items size equals: 2.
	self assert: items first left equals: 0.
	self assert: items second right equals: 400.
	self assert: items first width < 100
]

{ #category : 'tests' }
WbFlexTest >> testStretchedItemsFillTheirBackground [
	"The box of the element inside a stretched item is as high as the item."

	| renderer root items |
	renderer := WbRenderer new.
	renderer styleSheet: (WbCssParser parse: self boxesCss).
	root := renderer render: (WbHtmlParser parse: self boxes).
	root constraintsDo: [ :constraints | constraints horizontal exact: 400 ].
	root forceLayout.
	items := root children first children.
	self assert: items first children first height equals: items second height.
	self assert: items second height > 30
]

{ #category : 'tests' }
WbFlexTest >> testTextAndInlineChildrenBecomeItems [

	| items |
	items := self itemsOf: '<nav>text<a href=x style="padding: 0 10px">link</a></nav>' css: 'nav { display: flex }'.
	self assert: items size equals: 2.
	self assert: items second left equals: items first right.
	self assert: items second width > 20
]

{ #category : 'tests' }
WbFlexTest >> testWrap [

	| items |
	items := self itemsOf: self boxes css: 'nav { display: flex; flex-wrap: wrap; row-gap: 5px } nav div { width: 150px }'.
	self assert: (items collect: [ :each | each left ]) equals: #( 0 150 0 ).
	self assert: items third top equals: items second bottom + 5
]
