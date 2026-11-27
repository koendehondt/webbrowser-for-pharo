Class {
	#name : 'WbCascadeTest',
	#superclass : 'TestCase',
	#category : 'WbBrowser-Tests',
	#package : 'WbBrowser-Tests'
}

{ #category : 'running' }
WbCascadeTest >> bordersOf: css [
	"Answer the widths and the colors of the four borders of a paragraph with the given declarations."

	| style |
	style := self styleOf: 'p' in: '<p>x' css: 'p { ' , css , ' }'.
	^ { ((1 to: 4) collect: [ :each | style borderWidthAt: each ]) asArray. ((1 to: 4) collect: [ :each | style borderColorAt: each ]) asArray }
]

{ #category : 'running' }
WbCascadeTest >> styleOf: aTag in: html css: css [
	"Answer the computed style of the first element with the given tag."

	| document sheet target path style |
	document := WbHtmlParser parse: html.
	sheet := WbCssParser parse: css.
	target := document firstElementNamed: aTag.
	path := OrderedCollection new.
	[ target isDocument ] whileFalse: [
		path addFirst: target.
		target := target parent ].
	style := WbStyle new.
	path do: [ :each | style := style childStyleFor: each sheet: sheet ].
	^ style
]

{ #category : 'tests' }
WbCascadeTest >> testAbsoluteElementsDoNotFloat [

	self deny: (self styleOf: 'p' in: '<p>x' css: 'p { position: absolute; top: 0; float: left }') isFloating
]

{ #category : 'tests' }
WbCascadeTest >> testBorder [

	| red blue |
	red := Color red.
	blue := Color blue.
	self assert: (self bordersOf: 'border: 2px solid #ff0000') equals: { #( 2 2 2 2 ). { red. red. red. red } }.
	self assert: (self bordersOf: 'color: #0000ff; border: solid') equals: { #( 3 3 3 3 ). { blue. blue. blue. blue } }.
	self assert: (self bordersOf: 'border: 2px solid red; border: none') first equals: #( 0 0 0 0 ).
	self assert: (self bordersOf: 'border: 2px red') first equals: #( 0 0 0 0 ).
	self assert: (self bordersOf: 'border: thin dashed #ff0000') first equals: #( 1 1 1 1 )
]

{ #category : 'tests' }
WbCascadeTest >> testBorderLonghandsForAllSides [

	| red blue |
	red := Color red.
	blue := Color blue.
	self assert: (self bordersOf: 'border-style: solid; border-width: 1px 2px; border-color: #ff0000 #0000ff #ff0000') equals: { #( 1 2 1 2 ). { red. blue. red. blue } }.
	self assert: (self bordersOf: 'border-width: 1px 2px 3px 4px; border-style: solid none') first equals: #( 1 0 3 0 ).
	self assert: (self bordersOf: 'border: 1px solid transparent; border-color: #ff0000') second equals: { red. red. red. red }
]

{ #category : 'tests' }
WbCascadeTest >> testBorderOnOneSide [

	| red |
	red := Color red.
	self assert: (self bordersOf: 'border-bottom: 5px solid #ff0000') equals: { #( 0 0 5 0 ). { nil. nil. red. nil } }.
	self assert: (self bordersOf: 'border: 0 none; border-bottom: 5px solid #ff0000') equals: { #( 0 0 5 0 ). { nil. nil. red. nil } }.
	self assert: (self bordersOf: 'border: 1px solid #ff0000; border-left: none') first equals: #( 1 1 1 0 ).
	self assert: (self bordersOf: 'border: 1px solid #ff0000; border-top-width: 4px; border-right-style: none; border-left-color: #0000ff') equals: { #( 4 0 1 1 ). { red. nil. red. Color blue } }
]

{ #category : 'tests' }
WbCascadeTest >> testBorderRadius [

	| radii |
	radii := [ :css | (self styleOf: 'p' in: '<p>x' css: 'p { ' , css , ' }') borderRadii ].
	self assert: (radii value: 'border-radius: 6px') equals: #( 6 6 6 6 ).
	self assert: (radii value: 'border-radius: 1px 2px') equals: #( 1 2 1 2 ).
	self assert: (radii value: 'border-radius: 1px 2px 3px') equals: #( 1 2 3 2 ).
	self assert: (radii value: 'border-radius: 1px 2px 3px 4px / 5px') equals: #( 1 2 3 4 ).
	self assert: (radii value: 'border-radius: 6px; border-bottom-right-radius: 0; border-top-left-radius: 1em') equals: #( 16 6 0 6 ).
	self assert: (radii value: 'border-radius: 50%') first >= 1000.
	self assert: (radii value: 'border: 1px solid red') equals: #( 0 0 0 0 ).
	self assert: (self styleOf: 'p' in: '<p>x' css: 'p { border-radius: 6px }') hasRoundedCorners.
	self deny: (self styleOf: 'em' in: '<p><em>x' css: 'p { border-radius: 6px }') hasRoundedCorners
]

{ #category : 'tests' }
WbCascadeTest >> testBordersAreNotInherited [

	| style |
	style := self styleOf: 'em' in: '<p><em>x' css: 'p { border: 1px solid red }'.
	self assert: (style borderWidthAt: 1) equals: 0
]

{ #category : 'tests' }
WbCascadeTest >> testBoxShorthands [

	| style |
	style := self styleOf: 'p' in: '<p>x' css: 'p { margin: 1px 2px 3px 4px; padding: 1em 5px }'.
	self assert: style margins equals: #( 1 2 3 4 ).
	self assert: { style paddingTop. style paddingRight. style paddingBottom. style paddingLeft } equals: #( 16 5 16 5 ).
	style := self styleOf: 'p' in: '<p>x' css: 'p { margin: 10px; margin-top: 0; margin-left: -5px; padding: 10% }'.
	self assert: style margins equals: #( 0 10 10 -5 ).
	self deny: style hasPadding
]

{ #category : 'tests' }
WbCascadeTest >> testCenteredBlock [

	| style |
	style := self styleOf: 'div' in: '<div>x' css: 'div { max-width: 40em; margin: 0 auto }'.
	self assert: style isCentered.
	self assert: style maxWidth equals: 640.
	self deny: (self styleOf: 'div' in: '<div>x' css: 'div { margin-left: auto }') isCentered.
	self assert: (self styleOf: 'div' in: '<div>x' css: 'div { width: 50% }') maxWidth isNil
]

{ #category : 'tests' }
WbCascadeTest >> testDisplay [

	self assert: (self styleOf: 'p' in: '<p class=a>x' css: '.a { display: none }') isHidden.
	self assert: (self styleOf: 'li' in: '<ul><li>x' css: 'li { display: inline }') isInline.
	self assert: (self styleOf: 'span' in: '<span>x' css: 'span { display: flex }') display equals: #flex.
	self assert: (self styleOf: 'span' in: '<span>x' css: 'span { display: grid }') display equals: #block.
	self assert: (self styleOf: 'p' in: '<p>x' css: 'p { visibility: hidden }') isHidden.
	self assert: (self styleOf: 'p' in: '<p>x' css: 'p { position: absolute; width: 1px; clip: rect(0, 0, 0, 0) }') isHidden
]

{ #category : 'tests' }
WbCascadeTest >> testFlexGrow [

	self assert: (self styleOf: 'p' in: '<p>x' css: 'p { flex: 2 1 0% }') flexGrow equals: 2.
	self assert: (self styleOf: 'p' in: '<p>x' css: 'p { flex: auto }') flexGrow equals: 1.
	self assert: (self styleOf: 'p' in: '<p>x' css: 'p { flex-grow: 3; flex: none }') flexGrow equals: 0.
	self assert: (self styleOf: 'p' in: '<p>x' css: '') flexGrow equals: 0
]

{ #category : 'tests' }
WbCascadeTest >> testFlexProperties [

	| style |
	style := self styleOf: 'div' in: '<div>x' css: 'div { display: flex; flex-flow: row-reverse wrap; justify-content: space-between; align-items: center; gap: 4px 1em }'.
	self assert: style isFlexRow.
	self assert: style flexWrap.
	self assert: style justifyContent equals: #spaceBetween.
	self assert: style alignItems equals: #center.
	self assert: style rowGap equals: 4.
	self assert: style gap equals: 16.
	style := self styleOf: 'div' in: '<div>x' css: 'div { display: flex; flex-direction: column }'.
	self assert: style display equals: #flex.
	self deny: style isFlexRow
]

{ #category : 'tests' }
WbCascadeTest >> testFlexPropertiesAreNotInherited [

	| style |
	style := self styleOf: 'p' in: '<div><p>x' css: 'div { display: flex; gap: 5px; justify-content: center; flex: 1 }'.
	self assert: style display equals: #block.
	self assert: style gap equals: 0.
	self assert: style justifyContent equals: #start.
	self assert: style flexGrow equals: 0
]

{ #category : 'tests' }
WbCascadeTest >> testFloatAndClear [

	| style |
	style := self styleOf: 'p' in: '<div><p>x' css: 'div { float: left; clear: both } p { float: right }'.
	self assert: style isFloating.
	self assert: style float equals: #right.
	self deny: style clear.
	style := self styleOf: 'div' in: '<div><p>x' css: 'div { float: left; clear: both } div { float: none }'.
	self deny: style isFloating.
	self assert: style clear
]

{ #category : 'tests' }
WbCascadeTest >> testFontFamily [

	self assert: (self styleOf: 'p' in: '<p>x' css: '') fontFamilies equals: #( 'sans-serif' ).
	self assert: (self styleOf: 'em' in: '<p><em>x' css: 'p { font-family: "Open Sans", Arial, sans-serif }') fontFamilies equals: #( 'open sans' 'arial' 'sans-serif' ).
	self assert: (self styleOf: 'code' in: '<p><code>x' css: 'p { font-family: "Open Sans" }') fontFamilies equals: #( 'monospace' ).
	self assert: (self styleOf: 'p' in: '<p>x' css: 'p { font-family: Menlo, monospace }') monospace
]

{ #category : 'tests' }
WbCascadeTest >> testFontShorthand [

	| style |
	style := self styleOf: 'p' in: '<p>x' css: 'p { font-weight: bold; font: italic 300 20px/1.5 "Open Sans", sans-serif }'.
	self assert: style italic.
	self assert: style fontWeight equals: 300.
	self assert: style fontSize equals: 20.
	self assert: style lineHeight equals: 30.
	self assert: style fontFamilies equals: #( 'open sans' 'sans-serif' ).
	style := self styleOf: 'p' in: '<p>x' css: 'p { font-weight: bold; line-height: 3; font: 16px system-ui }'.
	self assert: style fontWeight equals: 400.
	self assert: style lineHeight isNil.
	self assert: style fontFamilies equals: #( 'system-ui' ).
	self assert: (self styleOf: 'p' in: '<p>x' css: 'p { font-size: 20px; font: caption }') fontSize equals: 20
]

{ #category : 'tests' }
WbCascadeTest >> testFontSize [

	self assert: (self styleOf: 'p' in: '<p>x' css: 'p { font-size: 1.5em } p { font-size: 2em }') fontSize equals: 32.
	self assert: (self styleOf: 'p' in: '<p>x' css: 'p { font-size: x-large }') fontSize equals: 24.
	self assert: (self styleOf: 'p' in: '<p>x' css: 'p { font-size: 10vw }') fontSize equals: 16
]

{ #category : 'tests' }
WbCascadeTest >> testFontWeight [

	| weight |
	weight := [ :html :css | (self styleOf: 'em' in: html css: css) fontWeight ].
	self assert: (weight value: '<em>x' value: '') equals: 400.
	self assert: (weight value: '<em>x' value: 'em { font-weight: 300 }') equals: 300.
	self assert: (weight value: '<b><em>x' value: '') equals: 700.
	self assert: (weight value: '<p><em>x' value: 'p { font-weight: 300 } em { font-weight: bolder }') equals: 400.
	self assert: (weight value: '<p><em>x' value: 'p { font-weight: 600 } em { font-weight: bolder }') equals: 900.
	self assert: (weight value: '<p><em>x' value: 'p { font-weight: 600 } em { font-weight: lighter }') equals: 400.
	self assert: (self styleOf: 'em' in: '<em>x' css: 'em { font-weight: 600 }') bold
]

{ #category : 'tests' }
WbCascadeTest >> testHeight [

	| style |
	style := self styleOf: 'p' in: '<p>x' css: 'p { height: 50px; min-height: 2em; overflow: hidden }'.
	self assert: style height equals: 50.
	self assert: style minHeight equals: 32.
	self assert: style overflowHidden.
	style := self styleOf: 'p' in: '<p>x' css: 'p { height: 50px; height: auto; overflow: hidden; overflow: visible }'.
	self assert: style height isNil.
	self deny: style overflowHidden.
	self assert: (self styleOf: 'p' in: '<p>x' css: 'p { height: 100% }') height isNil.
	self assert: (self styleOf: 'em' in: '<p><em>x' css: 'p { height: 50px }') height isNil
]

{ #category : 'tests' }
WbCascadeTest >> testImportant [

	self assert: (self styleOf: 'p' in: '<p id=b style="color: #0000ff">x' css: 'p { color: #ff0000 !important } #b { color: #00ff00 }') color equals: Color red.
	self assert: (self styleOf: 'p' in: '<p style="color: #0000ff !important">x' css: 'p { color: #ff0000 !important }') color equals: Color blue
]

{ #category : 'tests' }
WbCascadeTest >> testInheritance [

	| style |
	style := self styleOf: 'em' in: '<div class=a><p><em>x' css: '.a { color: #ff0000; font-size: 20px; margin-left: 10px; text-transform: uppercase }'.
	self assert: style color equals: Color red.
	self assert: style fontSize equals: 20.
	self assert: style textTransform equals: #uppercase.
	self assert: style marginLeft equals: 0
]

{ #category : 'tests' }
WbCascadeTest >> testLineHeight [

	| height |
	height := [ :tag :html :css | (self styleOf: tag in: html css: css) lineHeight ].
	self assert: (height value: 'p' value: '<p>x' value: '') isNil.
	self assert: (height value: 'p' value: '<p>x' value: 'p { font-size: 20px; line-height: 1.5 }') equals: 30.
	self assert: (height value: 'p' value: '<p>x' value: 'p { line-height: 24px }') equals: 24.
	self assert: (height value: 'p' value: '<p>x' value: 'p { line-height: 1.5em; font-size: 40px }') equals: 60.
	self assert: (height value: 'p' value: '<p>x' value: 'p { line-height: 150%; font-size: 20px }') equals: 30.
	self assert: (height value: 'p' value: '<p>x' value: 'p { line-height: 24px; line-height: normal }') isNil
]

{ #category : 'tests' }
WbCascadeTest >> testLineHeightInheritance [
	"A factor is inherited as a factor; a height relative to the font size is inherited as the number of pixels it came to."

	self assert: (self styleOf: 'em' in: '<p><em>x' css: 'p { line-height: 2 } em { font-size: 20px }') lineHeight equals: 40.
	self assert: (self styleOf: 'em' in: '<p><em>x' css: 'p { line-height: 2em; font-size: 10px } em { font-size: 20px }') lineHeight equals: 20.
	self assert: (self styleOf: 'em' in: '<p><em>x' css: 'p { line-height: 25px } em { font-size: 20px }') lineHeight equals: 25
]

{ #category : 'tests' }
WbCascadeTest >> testListPadding [
	"Lists are indented by their padding, which a stylesheet can take away."

	self assert: (self styleOf: 'ul' in: '<ul><li>x' css: '') paddingLeft equals: 40.
	self assert: (self styleOf: 'ol' in: '<ol><li>x' css: '') paddingLeft equals: 40.
	self assert: (self styleOf: 'ul' in: '<ul><li>x' css: '* { padding: 0 }') paddingLeft equals: 0.
	self assert: (self styleOf: 'li' in: '<ul><li>x' css: '') paddingLeft equals: 0
]

{ #category : 'tests' }
WbCascadeTest >> testNamedColorsAreThoseOfCss [

	self assert: (WbStyle colorFrom: 'green') equals: (Color fromHexString: '008000').
	self assert: (WbStyle colorFrom: 'Navy') equals: (Color fromHexString: '000080')
]

{ #category : 'tests' }
WbCascadeTest >> testNegativeMargins [

	| style |
	style := self styleOf: 'p' in: '<p>x' css: 'p { margin: -6px 10px 0 -5px }'.
	self assert: style margins equals: #( -6 10 0 -5 ).
	self assert: style marginTop equals: -6.
	self assert: style marginLeft equals: -5
]

{ #category : 'tests' }
WbCascadeTest >> testOpacity [

	self assert: (self styleOf: 'p' in: '<p>x' css: 'p { opacity: 0 }') isHidden.
	self deny: (self styleOf: 'p' in: '<p>x' css: 'p { opacity: 0.5 }') isHidden
]

{ #category : 'tests' }
WbCascadeTest >> testOtherBorderPropertiesAreIgnored [

	self assert: (self bordersOf: 'border: 1px solid red; border-radius: 4px; border-top-left-radius: 2px; border-collapse: collapse; border-image: none') first equals: #( 1 1 1 1 )
]

{ #category : 'tests' }
WbCascadeTest >> testPosition [

	| style |
	style := self styleOf: 'p' in: '<p>x' css: 'p { position: absolute; top: 10px; left: 50%; right: auto }'.
	self assert: style isAbsolute.
	self assert: style isPositioned.
	self assert: style offsets equals: { 10. nil. nil. #percent -> 50 }.
	style := self styleOf: 'p' in: '<p>x' css: 'p { position: relative; top: 10px }'.
	self deny: style isAbsolute.
	self assert: style isPositioned.
	style := self styleOf: 'p' in: '<p>x' css: 'p { position: absolute }'.
	self deny: style isAbsolute.
	style := self styleOf: 'p' in: '<p>x' css: 'p { position: fixed; inset: 0 5px }'.
	self assert: style offsets equals: #( 0 5 0 5 ).
	self deny: (self styleOf: 'p' in: '<p>x' css: 'p { top: 10px }') isPositioned
]

{ #category : 'tests' }
WbCascadeTest >> testSourceOrder [

	self assert: (self styleOf: 'p' in: '<p>x' css: 'p { color: #ff0000 } p { color: #0000ff }') color equals: Color blue
]

{ #category : 'tests' }
WbCascadeTest >> testSpecificityBeatsSourceOrder [

	self assert: (self styleOf: 'p' in: '<p class=a id=b>x' css: '#b { color: #ff0000 } .a { color: #00ff00 } p { color: #0000ff }') color equals: Color red.
	self assert: (self styleOf: 'p' in: '<div><p class=a>x' css: 'div p { color: #ff0000 } p { color: #0000ff }') color equals: Color red
]

{ #category : 'tests' }
WbCascadeTest >> testStyleAttributeBeatsStylesheet [

	self assert: (self styleOf: 'p' in: '<p id=b style="color: #0000ff">x' css: '#b { color: #ff0000 }') color equals: Color blue
]

{ #category : 'tests' }
WbCascadeTest >> testStylesheetBeatsDefaultsAndAttributes [

	| style |
	style := self styleOf: 'a' in: '<a href=x>x' css: 'a { color: #ff0000; text-decoration: none }'.
	self assert: style color equals: Color red.
	self deny: style underline.
	self assert: style href equals: 'x'.
	self assert: (self styleOf: 'td' in: '<table><tr><td bgcolor="#0000ff">x' css: 'td { background: #ff0000 }') background equals: Color red
]

{ #category : 'tests' }
WbCascadeTest >> testTransparentBorderHasAWidthButNoColor [

	self assert: (self bordersOf: 'border: 1px solid transparent') equals: #( #( 1 1 1 1 ) #( nil nil nil nil ) )
]

{ #category : 'tests' }
WbCascadeTest >> testVariableDefinedAfterItsUse [

	self assert: (self styleOf: 'p' in: '<p style="--main: #ff0000">x' css: 'p { color: var(--main) }') color equals: Color red
]

{ #category : 'tests' }
WbCascadeTest >> testVariables [

	| css |
	css := ':root { --main: #ff0000; --size: 20px } p { color: var(--main); font-size: var(--size); background: var(--missing, #0000ff); margin-left: var(--missing) }'.
	self assert: (self styleOf: 'p' in: '<html><body><p>x' css: css) color equals: Color red.
	self assert: (self styleOf: 'p' in: '<html><body><p>x' css: css) fontSize equals: 20.
	self assert: (self styleOf: 'p' in: '<html><body><p>x' css: css) background equals: Color blue.
	self assert: (self styleOf: 'p' in: '<html><body><p>x' css: css) marginLeft equals: 0
]

{ #category : 'tests' }
WbCascadeTest >> testVariablesAreInheritedAndCanBeRedefined [

	| css |
	css := 'html { --main: #ff0000 } .blue { --main: #0000ff } em { color: var(--main) }'.
	self assert: (self styleOf: 'em' in: '<html><p><em>x' css: css) color equals: Color red.
	self assert: (self styleOf: 'em' in: '<html><p class=blue><em>x' css: css) color equals: Color blue
]

{ #category : 'tests' }
WbCascadeTest >> testWidth [

	| style |
	style := self styleOf: 'p' in: '<p>x' css: 'p { width: 200px; max-width: 150px }'.
	self assert: style width equals: 200.
	self assert: style maxWidth equals: 150.
	style := self styleOf: 'p' in: '<p>x' css: 'p { max-width: 150px; max-width: none }'.
	self assert: style maxWidth isNil.
	style := self styleOf: 'p' in: '<p>x' css: 'p { width: 200px; width: 25% }'.
	self assert: style width isNil.
	self assert: style widthFraction equals: 1 / 4.
	style := self styleOf: 'p' in: '<p>x' css: 'p { width: 25%; width: auto }'.
	self assert: style widthFraction isNil.
	self deny: style borderBox.
	self assert: (self styleOf: 'p' in: '<p>x' css: '* { box-sizing: border-box }') borderBox
]
