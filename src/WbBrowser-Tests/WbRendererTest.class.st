Class {
	#name : 'WbRendererTest',
	#superclass : 'TestCase',
	#category : 'WbBrowser-Tests',
	#package : 'WbBrowser-Tests'
}

{ #category : 'running' }
WbRendererTest >> boundsOfText: aString in: anElement [
	"Answer the bounds, relative to anElement, of the first text element showing aString."

	anElement allChildrenBreadthFirstDo: [ :each |
		((each isKindOf: BlTextElement) and: [ each text asString trimBoth = aString ]) ifTrue: [
			^ (each bounds inSpace asRectangle) translateBy: anElement bounds inSpace asRectangle origin negated ] ].
	^ nil
]

{ #category : 'running' }
WbRendererTest >> placeholdersIn: anElement [

	| placeholders |
	placeholders := OrderedCollection new.
	anElement allChildrenBreadthFirstDo: [ :each | (each isKindOf: WbPlaceholderElement) ifTrue: [ placeholders add: each ] ].
	^ placeholders
]

{ #category : 'running' }
WbRendererTest >> render: aString [
	"Answer the laid out element for the given source, 400 pixels wide."

	| element |
	element := WbRenderer new render: (WbHtmlParser parse: aString).
	element constraintsDo: [ :constraints | constraints horizontal exact: 400 ].
	element forceLayout.
	^ element
]

{ #category : 'running' }
WbRendererTest >> render: html css: css [

	| renderer element |
	renderer := WbRenderer new.
	renderer styleSheet: (WbCssParser parse: css).
	element := renderer render: (WbHtmlParser parse: html).
	element constraintsDo: [ :constraints | constraints horizontal exact: 400 ].
	element forceLayout.
	^ element
]

{ #category : 'tests' }
WbRendererTest >> testBlockImageIsNotPartOfALine [
	"Whitespace after an image with a block display is not rendered: there is no line after the image."

	| renderer root image block |
	renderer := WbRenderer browser: (WbImageBrowserStub extent: 100 @ 40) baseUrl: 'http://host/'.
	renderer styleSheet: (WbCssParser parse: 'body { margin: 0 } img { display: block } div { border-bottom: 1px solid red }').
	root := renderer render: (WbHtmlParser parse: '<body><div><img src=a.png>
	</div></body>').
	root constraintsDo: [ :constraints | constraints horizontal exact: 100 ].
	root forceLayout.
	root allChildrenBreadthFirstDo: [ :each | (each isKindOf: WbImageElement) ifTrue: [ image := each ] ].
	block := root children first children first.
	self assert: image extent equals: 100 @ 40.
	self assert: block height equals: 41.
	self assert: (self wordsIn: root) isEmpty
]

{ #category : 'tests' }
WbRendererTest >> testBlocksAreStackedVertically [

	| root |
	root := self render: '<p>one</p><p>two</p>'.
	self assert: root children size equals: 2.
	self assert: root children second bounds inParent top >= root children first bounds inParent bottom
]

{ #category : 'tests' }
WbRendererTest >> testBodyMargin [

	| root |
	root := self render: '<body><p>x</p></body>' css: ''.
	self assert: root children first bounds inParent left equals: 8.
	root := self render: '<body><p>x</p></body>' css: 'body { margin: 0 }'.
	self assert: root children first bounds inParent left equals: 0
]

{ #category : 'tests' }
WbRendererTest >> testBorderOfABoxWithRoundedCorners [
	"A border that is the same on all sides follows the corners; otherwise the sides are strips."

	| root |
	root := self render: '<div class=a>text</div><div class=b>text</div>' css: 'div { border-radius: 6px; border: 2px solid #ff0000 } .b { border-top-width: 4px }'.
	self assert: root children first border width equals: 2.
	self assert: root children first border paint color equals: Color red.
	self assert: root children first children size equals: 1.
	self assert: root children first children first bounds inParent asRectangle origin equals: 2 @ 2.
	self assert: root children second children size equals: 5
]

{ #category : 'tests' }
WbRendererTest >> testBorderOnOneSide [
	"A border is a strip along an edge of the block, which makes room for it."

	| root block strip |
	root := self render: '<div>text</div><p>next</p>' css: 'div { border-bottom: 5px solid #ff0000 }'.
	block := root children first.
	strip := block children detect: [ :each | each constraints ignoredByLayout ].
	self assert: strip background paint color equals: Color red.
	self assert: strip bounds inParent asRectangle equals: (0 @ (block height - 5) corner: block width @ block height).
	self assert: (block children detect: [ :each | each constraints ignoredByLayout not ]) bounds inParent bottom equals: block height - 5
]

{ #category : 'tests' }
WbRendererTest >> testBordersOnAllSides [

	| root block strips content |
	root := self render: '<div>text</div>' css: 'div { border: 2px solid #ff0000; padding: 3px }'.
	block := root children first.
	strips := block children select: [ :each | each constraints ignoredByLayout ].
	content := (block children detect: [ :each | each constraints ignoredByLayout not ]) bounds inParent asRectangle.
	self assert: strips size equals: 4.
	self assert: content origin equals: 5 @ 5.
	self assert: content corner equals: block extent - (5 @ 5)
]

{ #category : 'tests' }
WbRendererTest >> testCentredBlockImage [

	| renderer root image |
	renderer := WbRenderer browser: (WbImageBrowserStub extent: 100 @ 40) baseUrl: 'http://host/'.
	renderer styleSheet: (WbCssParser parse: 'body { margin: 0 } img { display: block; margin: 10px auto }').
	root := renderer render: (WbHtmlParser parse: '<body><img src=a.png></body>').
	root constraintsDo: [ :constraints | constraints horizontal exact: 400 ].
	root forceLayout.
	root allChildrenBreadthFirstDo: [ :each | (each isKindOf: WbImageElement) ifTrue: [ image := each ] ].
	self assert: (image bounds inSpace asRectangle left - root bounds inSpace asRectangle left) equals: 150.
	self assert: (image bounds inSpace asRectangle top - root bounds inSpace asRectangle top) equals: 10
]

{ #category : 'tests' }
WbRendererTest >> testHeight [

	| root |
	root := self render: '<div class=a>one<br>two<br>three<br>four</div><div class=b>x</div><div class=c>x</div><p>next</p>' css: '.a { height: 30px } .b { height: 30px; padding: 10px } .c { height: 30px; padding: 10px; box-sizing: border-box }'.
	self assert: (root children collect: [ :each | each height ]) asArray allButLast equals: #( 30 50 30 ).
	self assert: root children second bounds inParent top equals: root children first bounds inParent bottom.
	self deny: root children first clipChildren
]

{ #category : 'tests' }
WbRendererTest >> testHeightOfFloatsAndFlexItems [

	| root |
	root := self render: '<nav><a href=x>one</a><b>two</b></nav>' css: 'nav { display: flex; align-items: flex-start } a { height: 50px; padding: 15px; box-sizing: border-box }'.
	self assert: root children first children first height equals: 50.
	self assert: root children first height equals: 50
]

{ #category : 'tests' }
WbRendererTest >> testHiddenElementsAreNotRendered [

	self assert: (self wordsIn: (self render: '<head><title>t</title><style>p {}</style></head><script>x</script><p>shown</p>')) asArray equals: #( 'shown' )
]

{ #category : 'tests' }
WbRendererTest >> testHiddenUnsupportedElementsHaveNoPlaceholder [

	self assert: (self placeholdersIn: (self render: '<svg style="display: none"></svg><svg width=0 height=0></svg><iframe hidden></iframe>')) isEmpty
]

{ #category : 'tests' }
WbRendererTest >> testImageWithoutBrowserShowsAlternativeText [

	self assert: (self wordsIn: (self render: '<img src="a.png" alt="A picture">')) asArray equals: #( 'A ' 'picture' )
]

{ #category : 'tests' }
WbRendererTest >> testLineBreak [

	| root flow |
	root := self render: '<div>one<br>two</div>'.
	flow := root children first children first.
	self assert: flow children size equals: 2.
	self assert: flow children second bounds inParent top >= flow children first bounds inParent bottom
]

{ #category : 'tests' }
WbRendererTest >> testLineHeight [
	"Each line is as high as the line height, with the text centred in it."

	| root word natural |
	natural := (self render: '<p>word</p>' css: 'p { margin: 0; font-size: 40px }') children first height.
	root := self render: '<p>word<br>word</p>' css: 'p { margin: 0; font-size: 40px; line-height: 1.5 }'.
	self assert: root children first height equals: 120.
	word := root children first children first children first.
	self assert: word height equals: 60.
	self assert: word leading equals: 60 - natural / 2
]

{ #category : 'tests' }
WbRendererTest >> testListIndentation [
	"The text of an item starts 40 pixels in, and the marker is just before it."

	| root text marker |
	root := self render: '<body><ul><li>item</li></ul></body>' css: 'body { margin: 0 }'.
	text := self boundsOfText: 'item' in: root.
	marker := self boundsOfText: (Character value: 8226) asString in: root.
	self assert: text left equals: 40.
	self assert: marker right equals: 32.
	self assert: marker top equals: text top
]

{ #category : 'tests' }
WbRendererTest >> testListIndentationWithoutPadding [
	"A stylesheet that takes away the padding of lists and gives the items a margin: the marker is in that margin."

	| root text marker |
	root := self render: '<body><ul><li>item</li></ul></body>' css: '* { margin: 0; padding: 0 } ul li { margin-left: 30px }'.
	text := self boundsOfText: 'item' in: root.
	marker := self boundsOfText: (Character value: 8226) asString in: root.
	self assert: text left equals: 30.
	self assert: marker right equals: 22
]

{ #category : 'tests' }
WbRendererTest >> testListMarkers [

	| words |
	words := self wordsIn: (self render: '<ol start=3><li>a<li>b</ol><ul><li>c</ul>').
	self assert: words size equals: 6.
	self assert: (words includesAll: { '3.'. '4.'. (Character value: 8226) asString })
]

{ #category : 'tests' }
WbRendererTest >> testListWithoutMarkers [

	self assert: (self wordsIn: (self render: '<ul><li>a<li>b</ul>' css: 'ul { list-style: none }')) asArray equals: #( 'a' 'b' )
]

{ #category : 'tests' }
WbRendererTest >> testMarkerInTheMarginOfTheList [
	"A stylesheet that indents lists with a margin and not with padding: the marker is outside the list, which must not clip it."

	| root list |
	root := self render: '<body><ul><li>item</li></ul></body>' css: 'body { margin: 0 } ul { padding: 0; margin-left: 30px }'.
	self assert: (self boundsOfText: 'item' in: root) left equals: 30.
	self assert: (self boundsOfText: (Character value: 8226) asString in: root) right equals: 22.
	list := root children first children first.
	self assert: list bounds inParent left equals: 30.
	self deny: list clipChildren
]

{ #category : 'tests' }
WbRendererTest >> testMaxWidthAndCentering [

	| root block |
	root := self render: '<div>text</div>' css: 'div { max-width: 100px; margin: 0 auto; padding: 0 10px }'.
	block := root children first.
	self assert: block width equals: 120.
	self assert: block bounds inParent left equals: 400 - 120 / 2
]

{ #category : 'tests' }
WbRendererTest >> testMinHeight [

	| root |
	root := self render: '<div>x</div><div>one<br>two<br>three<br>four</div>' css: 'div { min-height: 50px }'.
	self assert: root children first height equals: 50.
	self assert: root children second height > 50
]

{ #category : 'tests' }
WbRendererTest >> testNegativeHorizontalMarginsWidenABlock [
	"A row that undoes the padding of its container."

	| root container row |
	root := self render: '<body><div class=container><div class=row>text</div></div></body>' css: 'body { margin: 0 } .container { padding: 0 15px } .row { margin: 0 -15px }'.
	container := root children first children first.
	row := container children first.
	self assert: row bounds inParent left equals: 0.
	self assert: row width equals: container width
]

{ #category : 'tests' }
WbRendererTest >> testNegativeMarginAndMarginCollapsing [

	| root blocks |
	root := self render: '<body><p class=a>one</p><p class=b>two</p><p class=c>three</p></body>' css: 'body { margin: 0 } p { margin: 0 } .a { margin-bottom: 20px } .b { margin-top: 30px; margin-bottom: 20px } .c { margin-top: -5px }'.
	blocks := root children first children.
	self assert: blocks second bounds inParent top equals: blocks first bounds inParent bottom + 30.
	self assert: blocks third bounds inParent top equals: blocks second bounds inParent bottom + 15
]

{ #category : 'tests' }
WbRendererTest >> testNegativeTopMarginPullsABlockUp [
	"The sticky footer: a block with room at its bottom, into which the next block is pulled up."

	| root main footer |
	root := self render: '<body><div id=main>text</div><div id=footer>footer</div></body>' css: 'body { margin: 0 } #main { padding-bottom: 100px } #footer { margin-top: -81px; height: 80px }'.
	main := root children first children first.
	footer := root children first children second.
	self assert: footer height equals: 80.
	self assert: footer bounds inParent top equals: main bounds inParent bottom - 81.
	self assert: root height equals: main height - 1
]

{ #category : 'tests' }
WbRendererTest >> testNestedListIndentation [

	| root |
	root := self render: '<body><ul><li>outer<ul><li>inner</li></ul></li></ul></body>' css: 'body { margin: 0 }'.
	self assert: (self boundsOfText: 'outer' in: root) left equals: 40.
	self assert: (self boundsOfText: 'inner' in: root) left equals: 80
]

{ #category : 'tests' }
WbRendererTest >> testOverflowHidden [

	| root |
	root := self render: '<div>one<br>two<br>three</div>' css: 'div { height: 30px; overflow: hidden }'.
	self assert: root children first clipChildren
]

{ #category : 'tests' }
WbRendererTest >> testPlaceholderDefaultExtent [

	self assert: (self placeholdersIn: (self render: '<canvas></canvas>')) first extent equals: 300 @ 150.
	self assert: (self placeholdersIn: (self render: '<audio controls></audio>')) first extent equals: 300 @ 54.
	self assert: (self placeholdersIn: (self render: '<svg></svg>' css: 'svg { width: 80px; height: 40px }')) first extent equals: 80 @ 40
]

{ #category : 'tests' }
WbRendererTest >> testPlaceholderInTheText [
	"Math has no size of its own: the placeholder is as large as its label needs."

	| placeholder |
	placeholder := (self placeholdersIn: (self render: '<p>The formula <math><mi>x</mi><mo>=</mo><mn>1</mn></math> is simple.</p>')) first.
	self assert: placeholder labelText equals: 'math not supported yet'.
	self assert: placeholder showsLabel.
	self assert: placeholder height < 30.
	self assert: (placeholder width between: 100 and: 200)
]

{ #category : 'tests' }
WbRendererTest >> testPlaceholderIsScaledDownToFit [

	self assert: (self placeholdersIn: (self render: '<div><iframe width=800 height=400></iframe></div>' css: 'div { width: 200px }')) first extent equals: 200 @ 100
]

{ #category : 'tests' }
WbRendererTest >> testPlaceholdersAreNotNested [
	"A placeholder stands for the whole element: what is inside it is not rendered, not even as another placeholder."

	| root placeholders |
	root := self render: '<video width=200 height=100><source src=a.mp4><p>No video</p><object><embed></object></video>'.
	placeholders := self placeholdersIn: root.
	self assert: placeholders size equals: 1.
	self assert: placeholders first labelText equals: 'video not supported yet'.
	self assert: (self wordsIn: root) asArray equals: #( 'video not supported yet' )
]

{ #category : 'tests' }
WbRendererTest >> testPreformattedText [

	self
		assert: (self wordsIn: (self render: '<pre>
a  b
  c</pre>')) asArray
		equals: #( 'a  b' '  c' )
]

{ #category : 'tests' }
WbRendererTest >> testResolve [

	| renderer |
	renderer := WbRenderer browser: nil baseUrl: 'http://host/a/b.html'.
	self assert: (renderer resolve: 'c.html') asString equals: 'http://host/a/c.html'.
	self assert: (renderer resolve: '/d') asString equals: 'http://host/d'.
	self assert: (renderer resolve: 'https://other/') asString equals: 'https://other/'
]

{ #category : 'tests' }
WbRendererTest >> testRoundedCorners [

	| root block |
	root := self render: '<div class=a>text</div><div>text</div>' css: '.a { border-radius: 6px 0; background: #ff0000 }'.
	block := root children first.
	self assert: block geometry cornerRadii topLeft equals: 6.
	self assert: block geometry cornerRadii topRight equals: 0.
	self assert: block geometry cornerRadii bottomRight equals: 6.
	self deny: (root children second geometry isKindOf: BlRoundedRectangleGeometry)
]

{ #category : 'tests' }
WbRendererTest >> testSmallLineHeightIsNotClipped [

	| root |
	root := self render: '<p>word</p>' css: 'p { margin: 0; font-size: 40px; line-height: 1 }'.
	self assert: root children first height equals: 40.
	self assert: root children first children first children first leading < 0.
	self deny: root children first children first clipChildren
]

{ #category : 'tests' }
WbRendererTest >> testSmallPlaceholderHasNoLabel [

	| placeholder |
	placeholder := (self placeholdersIn: (self render: '<svg width=16 height=16><path d="M0 0"/></svg>')) first.
	self assert: placeholder extent equals: 16 @ 16.
	self deny: placeholder showsLabel
]

{ #category : 'tests' }
WbRendererTest >> testSpaceBetweenInlineElements [

	self assert: (self wordsIn: (self render: '<p><b>a</b> <i>b</i><u>c</u></p>')) asArray equals: #( 'a' ' ' 'b' 'c' )
]

{ #category : 'tests' }
WbRendererTest >> testStylesheetHidesElements [

	self
		assert: (self wordsIn: (self render: '<p class=a>hidden</p><p>shown</p>' css: '.a { display: none }')) asArray
		equals: #( 'shown' )
]

{ #category : 'tests' }
WbRendererTest >> testTableColumnsShareTheWidth [

	| root row |
	root := self render: '<table><tr><td>a</td><td>' , ((1 to: 30) inject: String new into: [ :text :each | text , 'word ' ]) , '</td></tr></table>'.
	row := root children first children first.
	self assert: row children size equals: 2.
	self assert: row children first width < row children second width.
	self assert: (row children first width + row children second width closeTo: row width)
]

{ #category : 'tests' }
WbRendererTest >> testTextTransform [

	self assert: (self wordsIn: (self render: '<p>Hello world</p>' css: 'p { text-transform: uppercase }')) asArray equals: #( 'HELLO ' 'WORLD' )
]

{ #category : 'tests' }
WbRendererTest >> testTextWraps [

	| narrow wide |
	narrow := self render: '<p>' , (String new: 400 withAll: $a) , '</p>'.
	wide := self render: '<p>' , ((1 to: 100) inject: String new into: [ :text :each | text , 'aaa ' ]) , '</p>'.
	self assert: wide height > narrow height.
	self assert: wide width equals: 400
]

{ #category : 'tests' }
WbRendererTest >> testTransparentBorderTakesRoom [

	| root block |
	root := self render: '<div>text</div>' css: 'div { border: 4px solid transparent }'.
	block := root children first.
	self assert: block children size equals: 1.
	self assert: block children first bounds inParent asRectangle origin equals: 4 @ 4
]

{ #category : 'tests' }
WbRendererTest >> testUnsupportedElementIsAPlaceholder [

	| placeholder |
	placeholder := (self placeholdersIn: (self render: '<p>before</p><iframe src="https://example.com" width=200 height=100></iframe><p>after</p>')) first.
	self assert: placeholder labelText equals: 'iframe not supported yet'.
	self assert: placeholder extent equals: 200 @ 100.
	self assert: placeholder showsLabel.
	self assert: (placeholder children first bounds inParent asRectangle center closeTo: 100 @ 50)
]

{ #category : 'tests' }
WbRendererTest >> testWhitespaceIsCollapsed [

	self
		assert: (self wordsIn: (self render: '<p>  Hello
		big   world </p>')) asArray
		equals: #( 'Hello ' 'big ' 'world ' )
]

{ #category : 'tests' }
WbRendererTest >> testWidthWithBorders [

	| root |
	root := self render: '<div class=a>x</div><div class=b>y</div>' css: 'div { width: 100px; border: 5px solid red } .b { box-sizing: border-box }'.
	self assert: root children first width equals: 110.
	self assert: root children second width equals: 100
]

{ #category : 'running' }
WbRendererTest >> wordsIn: anElement [

	| words |
	words := OrderedCollection new.
	anElement allChildrenBreadthFirstDo: [ :each |
		(each isKindOf: BlTextElement) ifTrue: [ words add: each text asString ] ].
	^ words
]
