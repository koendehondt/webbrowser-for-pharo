Class {
	#name : 'WbImageTest',
	#superclass : 'TestCase',
	#category : 'WbBrowser-Tests',
	#package : 'WbBrowser-Tests'
}

{ #category : 'running' }
WbImageTest >> imageIn: html css: css naturalExtent: aPoint [
	"Answer the image element of the given source, rendered 400 pixels wide without body margin, with an image of the given extent."

	| renderer root |
	renderer := WbRenderer browser: (WbImageBrowserStub extent: aPoint) baseUrl: 'http://host/'.
	renderer styleSheet: (WbCssParser parse: css).
	root := renderer render: (WbHtmlParser parse: html).
	root padding: BlInsets empty.
	root constraintsDo: [ :constraints | constraints horizontal exact: 400 ].
	root forceLayout.
	root allChildrenBreadthFirstDo: [ :each | (each isKindOf: WbImageElement) ifTrue: [ ^ each ] ].
	^ nil
]

{ #category : 'tests' }
WbImageTest >> testImageInAFlexItemKeepsItsNaturalExtent [

	| image |
	image := self imageIn: '<nav><a href=x><img src=a.png></a><span>text</span></nav>' css: 'nav { display: flex }' naturalExtent: 100 @ 33.
	self assert: image extent equals: 100 @ 33
]

{ #category : 'tests' }
WbImageTest >> testImageInAFloatKeepsItsNaturalExtent [
	"A float shrinks to fit its contents, so its width depends on that of the image and not the other way around."

	| image |
	image := self imageIn: '<a class=brand href=x><img src=a.png></a><p>text</p>' css: '.brand { float: left; padding: 15px }' naturalExtent: 100 @ 33.
	self assert: image extent equals: 100 @ 33
]

{ #category : 'tests' }
WbImageTest >> testNaturalExtent [

	self assert: (self imageIn: '<p><img src=a.png></p>' css: '' naturalExtent: 100 @ 33) extent equals: 100 @ 33
]

{ #category : 'tests' }
WbImageTest >> testNegativeMarginMovesTheImageOutOfItsLine [

	| image |
	image := self imageIn: '<div><img src=a.png></div>' css: 'div { padding: 15px } img { margin-top: -6px; margin-right: 10px }' naturalExtent: 100 @ 33.
	self assert: image bounds inParent asRectangle equals: (0 @ -6 corner: 100 @ 27).
	self assert: image parent height equals: 27.
	self deny: image parent clipChildren
]

{ #category : 'tests' }
WbImageTest >> testWideImageInAFloatIsScaledDown [

	| image |
	image := self imageIn: '<div class=l><img src=a.png></div>' css: '.l { float: left }' naturalExtent: 800 @ 200.
	self assert: image extent equals: 400 @ 100
]

{ #category : 'tests' }
WbImageTest >> testWideImageIsScaledDown [

	self assert: (self imageIn: '<p><img src=a.png></p>' css: '' naturalExtent: 800 @ 200) extent equals: 400 @ 100.
	self assert: (self imageIn: '<div><img src=a.png></div>' css: 'div { width: 200px }' naturalExtent: 800 @ 200) extent equals: 200 @ 50
]

{ #category : 'tests' }
WbImageTest >> testWidthAndHeightAttributes [

	self assert: (self imageIn: '<img src=a.png width=50>' css: '' naturalExtent: 100 @ 40) extent equals: 50 @ 20.
	self assert: (self imageIn: '<img src=a.png height=20>' css: '' naturalExtent: 100 @ 40) extent equals: 50 @ 20.
	self assert: (self imageIn: '<img src=a.png width=30 height=30>' css: '' naturalExtent: 100 @ 40) extent equals: 30 @ 30
]

{ #category : 'tests' }
WbImageTest >> testWidthAndHeightOfTheStyle [

	self assert: (self imageIn: '<img src=a.png width=80>' css: 'img { width: 50px }' naturalExtent: 100 @ 40) extent equals: 50 @ 20.
	self assert: (self imageIn: '<img src=a.png>' css: 'img { height: 20px }' naturalExtent: 100 @ 40) extent equals: 50 @ 20
]
