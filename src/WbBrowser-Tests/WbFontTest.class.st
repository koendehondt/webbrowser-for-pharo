"
I test the parsing of @font-face rules, the registration of fonts with Alexandrie and the font matching. The test fonts are copies of Source Sans Pro, registered under made-up family names that I remove again.
"
Class {
	#name : 'WbFontTest',
	#superclass : 'TestCase',
	#category : 'WbBrowser-Tests',
	#package : 'WbBrowser-Tests'
}

{ #category : 'running' }
WbFontTest >> registerFamily: aName weights: weights [

	weights do: [ :each |
		WbFonts register: (WbFontFace new
			family: aName;
			weight: each;
			bytes: self sourceSansBytes;
			yourself) ]
]

{ #category : 'running' }
WbFontTest >> sourceSansBytes [

	^ ((AeFontManager globalInstance entriesByFamilyName at: 'source sans pro') detect: [ :each | each slantWeightStretch = { AeFontSlant normal. AeFontWeight normal. AeFontStretch normal } ]) bytes
]

{ #category : 'running' }
WbFontTest >> tearDown [

	#( 'wb test sans' 'wb test sans 2' ) do: [ :each | AeFontManager globalInstance entriesByFamilyName removeKey: each ifAbsent: [  ] ].
	super tearDown
]

{ #category : 'tests' }
WbFontTest >> testFirstAvailableFamily [

	self registerFamily: 'Wb Test Sans 2' weights: #( 400 ).
	self assert: (WbFonts fontFor: #( 'no such font' 'wb test sans 2' 'serif' ) weight: 400 italic: false) first equals: 'Wb Test Sans 2'.
	self assert: (WbFonts fontFor: #( 'no such font' 'monospace' ) weight: 400 italic: false) first equals: 'Source Code Pro'.
	self assert: (WbFonts fontFor: #( 'no such font' ) weight: 400 italic: false) first equals: 'Source Sans Pro'.
	self assert: (WbFonts fontFor: #( 'serif' ) weight: 400 italic: false) first equals: 'Inria Serif'
]

{ #category : 'tests' }
WbFontTest >> testFontFaceRules [

	| sheet faces |
	sheet := WbCssParser new
		baseUrl: 'https://example.com/css/site.css' asZnUrl;
		parse: '@font-face { font-family: "My Font"; font-weight: 700; font-style: italic; src: local("My Font"), url(fonts/my.woff2) format("woff2"), url(fonts/my.ttf) format("truetype") } @font-face { src: url(x.ttf) } p { color: red }'.
	faces := sheet fontFaces.
	self assert: faces size equals: 1.
	self assert: faces first family equals: 'My Font'.
	self assert: faces first weight equals: 700.
	self assert: faces first italic.
	self assert: (faces first sources collect: [ :each | each key asString ]) equals: #( 'https://example.com/css/fonts/my.woff2' 'https://example.com/css/fonts/my.ttf' ).
	self assert: (faces first sources collect: [ :each | each value ]) equals: #( 'woff2' 'truetype' ).
	self assert: sheet ruleCount equals: 1
]

{ #category : 'tests' }
WbFontTest >> testRegisteredFontIsChosen [

	self registerFamily: 'Wb Test Sans' weights: #( 300 400 600 ).
	self assert: (WbFonts fontFor: #( 'wb test sans' 'sans-serif' ) weight: 500 italic: false) equals: #( 'Wb Test Sans' 400 false ).
	self assert: (WbFonts fontFor: #( 'wb test sans' ) weight: 700 italic: false) equals: #( 'Wb Test Sans' 600 false ).
	self assert: (WbFonts fontFor: #( 'wb test sans' ) weight: 400 italic: true) equals: #( 'Wb Test Sans' 400 false )
]

{ #category : 'tests' }
WbFontTest >> testRegisteringTwiceKeepsTheFirstFace [

	| entries |
	self registerFamily: 'Wb Test Sans' weights: #( 400 400 ).
	entries := AeFontManager globalInstance entriesByFamilyName at: 'wb test sans'.
	self assert: entries size equals: 1
]

{ #category : 'tests' }
WbFontTest >> testTextUsesTheChosenFont [

	| renderer root word |
	self registerFamily: 'Wb Test Sans' weights: #( 400 600 ).
	renderer := WbRenderer new.
	renderer styleSheet: (WbCssParser parse: 'p { font-family: "Wb Test Sans", sans-serif; font-weight: bold }').
	root := renderer render: (WbHtmlParser parse: '<p>word</p>').
	root allChildrenBreadthFirstDo: [ :each | (each isKindOf: BlTextElement) ifTrue: [ word := each ] ].
	self assert: ((word text attributesAt: 1) detect: [ :each | each isKindOf: BlFontFamilyAttribute ]) name equals: 'Wb Test Sans'.
	self assert: ((word text attributesAt: 1) detect: [ :each | each isKindOf: BlFontWeightAttribute ]) weight equals: 600
]

{ #category : 'tests' }
WbFontTest >> testWeightMatching [
	"The CSS font matching algorithm for weights."

	| weights |
	weights := #( 300 400 600 700 800 ).
	self assert: (WbFonts closestWeightTo: 400 among: weights) equals: 400.
	self assert: (WbFonts closestWeightTo: 500 among: weights) equals: 400.
	self assert: (WbFonts closestWeightTo: 500 among: #( 300 500 700 )) equals: 500.
	self assert: (WbFonts closestWeightTo: 450 among: #( 300 500 700 )) equals: 500.
	self assert: (WbFonts closestWeightTo: 200 among: weights) equals: 300.
	self assert: (WbFonts closestWeightTo: 350 among: #( 300 500 )) equals: 300.
	self assert: (WbFonts closestWeightTo: 650 among: weights) equals: 700.
	self assert: (WbFonts closestWeightTo: 900 among: weights) equals: 800
]
