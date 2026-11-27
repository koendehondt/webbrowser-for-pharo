"
I am the computed style of an element: the presentation properties the renderer understands.

Ask the style of a parent element for the style of a child, optionally with the WbStyleSheet of the document:

	WbStyle new childStyleFor: anElement sheet: aStyleSheet

My values are the result of a cascade. In order of increasing precedence: the built-in default stylesheet keyed on tag names (#applyTag:), presentational attributes (#applyAttributes:), the matching rules of the stylesheet by specificity and source order, the style attribute, and finally the !important declarations of the last two. Custom properties and var() are supported. See the class side method #propertyAppliers for the CSS properties I understand; all others are ignored.
"
Class {
	#name : 'WbStyle',
	#superclass : 'Object',
	#instVars : [
		'display',
		'fontSize',
		'parentFontSize',
		'italic',
		'monospace',
		'color',
		'underline',
		'strike',
		'background',
		'textAlign',
		'textTransform',
		'pre',
		'href',
		'listMarker',
		'variables',
		'marginTop',
		'marginRight',
		'marginBottom',
		'marginLeft',
		'marginLeftAuto',
		'marginRightAuto',
		'paddingTop',
		'paddingRight',
		'paddingBottom',
		'paddingLeft',
		'borderWidths',
		'borderStyles',
		'borderColors',
		'width',
		'widthFraction',
		'maxWidth',
		'borderBox',
		'float',
		'clear',
		'position',
		'top',
		'right',
		'bottom',
		'left',
		'flexDirection',
		'flexWrap',
		'justifyContent',
		'alignItems',
		'gap',
		'rowGap',
		'flexGrow',
		'borderRadii',
		'height',
		'minHeight',
		'overflowHidden',
		'lineHeight',
		'fontFamilies',
		'fontWeight',
		'parentFontWeight'
	],
	#classVars : [
		'NamedColors',
		'PropertyAppliers'
	],
	#category : 'WbBrowser-Style',
	#package : 'WbBrowser',
	#tag : 'Style'
}

{ #category : 'constants' }
WbStyle class >> blockTags [

	^ #( 'html' 'body' 'div' 'p' 'section' 'article' 'aside' 'header' 'footer' 'main' 'nav' 'ul' 'ol' 'menu' 'dl' 'dt' 'dd' 'h1' 'h2' 'h3' 'h4' 'h5' 'h6' 'blockquote' 'pre' 'form' 'fieldset' 'legend' 'figure' 'figcaption' 'address' 'details' 'summary' 'center' 'caption' 'thead' 'tbody' 'tfoot' 'hgroup' 'noscript' )
]

{ #category : 'parsing' }
WbStyle class >> colorFrom: aString [
	"Answer the Color denoted by a CSS color value, or nil when it is transparent or not understood."

	| value |
	value := aString trimBoth asLowercase.
	value ifEmpty: [ ^ nil ].
	value first = $# ifTrue: [
		^ [ Color fromHexString: value ]
			on: Error
			do: [ nil ] ].
	(value beginsWith: 'rgb') ifTrue: [ ^ self rgbColorFrom: value ].
	(value beginsWith: 'light-dark(') ifTrue: [ ^ self colorFrom: ((value copyAfter: $() copyUpTo: $,) ].
	^ self namedColors at: value ifAbsent: [ nil ]
]

{ #category : 'constants' }
WbStyle class >> hiddenTags [

	^ #( 'head' 'script' 'style' 'meta' 'link' 'title' 'template' 'dialog' 'datalist' 'option' 'map' 'area' 'base' 'source' 'track' 'param' )
]

{ #category : 'constants' }
WbStyle class >> linkColor [

	^ Color r: 0.05 g: 0.2 b: 0.8
]

{ #category : 'constants' }
WbStyle class >> namedColors [
	"The CSS color keywords I know, with CSS values (which differ from those of the Pharo colors with the same name)."

	^ NamedColors ifNil: [
		| pairs |
		pairs := #( 'black' '000000' 'white' 'ffffff' 'red' 'ff0000' 'green' '008000' 'blue' '0000ff' 'yellow' 'ffff00' 'cyan' '00ffff' 'aqua' '00ffff' 'magenta' 'ff00ff' 'fuchsia' 'ff00ff' 'gray' '808080' 'grey' '808080' 'silver' 'c0c0c0' 'maroon' '800000' 'olive' '808000' 'lime' '00ff00' 'teal' '008080' 'navy' '000080' 'purple' '800080' 'orange' 'ffa500' 'pink' 'ffc0cb' 'brown' 'a52a2a' 'gold' 'ffd700' 'crimson' 'dc143c' 'indigo' '4b0082' 'violet' 'ee82ee' 'tomato' 'ff6347' 'coral' 'ff7f50' 'salmon' 'fa8072' 'khaki' 'f0e68c' 'beige' 'f5f5dc' 'ivory' 'fffff0' 'azure' 'f0ffff' 'lavender' 'e6e6fa' 'steelblue' '4682b4' 'royalblue' '4169e1' 'dodgerblue' '1e90ff' 'skyblue' '87ceeb' 'lightblue' 'add8e6' 'firebrick' 'b22222' 'gainsboro' 'dcdcdc' 'whitesmoke' 'f5f5f5' 'lightgray' 'd3d3d3' 'lightgrey' 'd3d3d3' 'darkgray' 'a9a9a9' 'darkgrey' 'a9a9a9' 'dimgray' '696969' 'dimgrey' '696969' 'slategray' '708090' 'darkgreen' '006400' 'darkblue' '00008b' 'darkred' '8b0000' 'darkorange' 'ff8c00' 'lightyellow' 'ffffe0' 'lightgreen' '90ee90' 'rebeccapurple' '663399' ).
		NamedColors := Dictionary new.
		1 to: pairs size by: 2 do: [ :index | NamedColors at: (pairs at: index) put: (Color fromHexString: (pairs at: index + 1)) ].
		NamedColors ]
]

{ #category : 'parsing' }
WbStyle class >> numberFrom: aString [
	"Answer the number at the start of aString, or nil."

	| trimmed end digits |
	trimmed := aString trimBoth.
	end := trimmed findFirst: [ :each | (each isDigit or: [ '.-' includes: each ]) not ].
	digits := end = 0
		ifTrue: [ trimmed ]
		ifFalse: [ trimmed first: end - 1 ].
	(digits anySatisfy: [ :each | each isDigit ]) ifFalse: [ ^ nil ].
	digits first = $. ifTrue: [ digits := '0' , digits ].
	^ [ Number readFrom: digits ]
		on: Error
		do: [ nil ]
]

{ #category : 'constants' }
WbStyle class >> propertyAppliers [
	"Answer a dictionary mapping the CSS properties I understand to the selector of the method that applies their value. The border properties are not in it: see #applyBorderProperty:value:."

	^ PropertyAppliers ifNil: [
		PropertyAppliers := Dictionary new
			at: 'color' put: #applyColor:;
			at: 'background' put: #applyBackground:;
			at: 'background-color' put: #applyBackground:;
			at: 'display' put: #applyDisplay:;
			at: 'visibility' put: #applyVisibility:;
			at: 'opacity' put: #applyOpacity:;
			at: 'font-weight' put: #applyFontWeight:;
			at: 'font-style' put: #applyFontStyle:;
			at: 'font-size' put: #applyFontSize:;
			at: 'font-family' put: #applyFontFamily:;
			at: 'font' put: #applyFont:;
			at: 'text-align' put: #applyTextAlign:;
			at: 'text-decoration' put: #applyTextDecoration:;
			at: 'text-decoration-line' put: #applyTextDecoration:;
			at: 'text-transform' put: #applyTextTransform:;
			at: 'white-space' put: #applyWhiteSpace:;
			at: 'line-height' put: #applyLineHeight:;
			at: 'margin' put: #applyMargin:;
			at: 'margin-top' put: #applyMarginTop:;
			at: 'margin-right' put: #applyMarginRight:;
			at: 'margin-bottom' put: #applyMarginBottom:;
			at: 'margin-left' put: #applyMarginLeft:;
			at: 'padding' put: #applyPadding:;
			at: 'padding-top' put: #applyPaddingTop:;
			at: 'padding-right' put: #applyPaddingRight:;
			at: 'padding-bottom' put: #applyPaddingBottom:;
			at: 'padding-left' put: #applyPaddingLeft:;
			at: 'width' put: #applyWidth:;
			at: 'max-width' put: #applyMaxWidth:;
			at: 'box-sizing' put: #applyBoxSizing:;
			at: 'height' put: #applyHeight:;
			at: 'min-height' put: #applyMinHeight:;
			at: 'overflow' put: #applyOverflow:;
			at: 'overflow-y' put: #applyOverflow:;
			at: 'float' put: #applyFloat:;
			at: 'clear' put: #applyClear:;
			at: 'position' put: #applyPosition:;
			at: 'top' put: #applyTop:;
			at: 'right' put: #applyRight:;
			at: 'bottom' put: #applyBottom:;
			at: 'left' put: #applyLeft:;
			at: 'inset' put: #applyInset:;
			at: 'list-style' put: #applyListStyle:;
			at: 'list-style-type' put: #applyListStyle:;
			at: 'clip' put: #applyClip:;
			at: 'clip-path' put: #applyClip:;
			at: 'flex-direction' put: #applyFlexDirection:;
			at: 'flex-wrap' put: #applyFlexWrap:;
			at: 'flex-flow' put: #applyFlexFlow:;
			at: 'justify-content' put: #applyJustifyContent:;
			at: 'align-items' put: #applyAlignItems:;
			at: 'gap' put: #applyGap:;
			at: 'grid-gap' put: #applyGap:;
			at: 'column-gap' put: #applyColumnGap:;
			at: 'row-gap' put: #applyRowGap:;
			at: 'flex-grow' put: #applyFlexGrow:;
			at: 'flex' put: #applyFlex:;
			yourself ]
]

{ #category : 'parsing' }
WbStyle class >> rgbColorFrom: aString [
	"Parse rgb(r, g, b) and rgba(r, g, b, a)."

	| numbers |
	numbers := ((aString copyAfter: $() copyUpTo: $)) substrings: ', /'.
	numbers := numbers collect: [ :each | self numberFrom: each ].
	(numbers size < 3 or: [ numbers includes: nil ]) ifTrue: [ ^ nil ].
	^ Color
		r: ((numbers at: 1) / 255 min: 1 max: 0)
		g: ((numbers at: 2) / 255 min: 1 max: 0)
		b: ((numbers at: 3) / 255 min: 1 max: 0)
		alpha: (numbers size > 3
			ifTrue: [ (numbers at: 4) min: 1 max: 0 ]
			ifFalse: [ 1 ])
]

{ #category : 'constants' }
WbStyle class >> unsupportedTags [
	"The elements that cannot be rendered, and that are shown as a placeholder with their name instead."

	^ #( 'svg' 'iframe' 'object' 'embed' 'video' 'audio' 'canvas' 'math' 'applet' 'frameset' )
]

{ #category : 'accessing' }
WbStyle >> alignItems [

	^ alignItems
]

{ #category : 'properties' }
WbStyle >> applyAlignItems: aString [
	"Baseline alignment is not supported: such items are aligned at the top."

	| value |
	value := aString substrings last.
	(#( 'stretch' 'normal' ) includes: value) ifTrue: [ ^ alignItems := #stretch ].
	(#( 'flex-start' 'start' 'self-start' 'baseline' ) includes: value) ifTrue: [ ^ alignItems := #start ].
	(#( 'flex-end' 'end' 'self-end' ) includes: value) ifTrue: [ ^ alignItems := #end ].
	value = 'center' ifTrue: [ alignItems := #center ]
]

{ #category : 'cascading' }
WbStyle >> applyAttributes: anElement [
	"Presentational attributes."

	(anElement hasAttribute: 'hidden') ifTrue: [ ^ display := #none ].
	(anElement attributeAt: 'align') ifNotNil: [ :value | self applyTextAlign: value asLowercase ].
	(anElement attributeAt: 'bgcolor') ifNotNil: [ :value |
		(self class colorFrom: value) ifNotNil: [ :aColor | background := aColor ] ].
	anElement tag = 'font' ifTrue: [
		(anElement attributeAt: 'color') ifNotNil: [ :value |
			(self class colorFrom: value) ifNotNil: [ :aColor | color := aColor ] ] ]
]

{ #category : 'properties' }
WbStyle >> applyBackground: aString [
	"Only background colors are supported: take the first color in the value."

	(#( 'none' 'transparent' ) includes: aString) ifTrue: [ ^ background := nil ].
	(WbCssParser split: aString at: Character space) do: [ :each |
		(self class colorFrom: each) ifNotNil: [ :aColor | ^ background := aColor ] ]
]

{ #category : 'borders' }
WbStyle >> applyBorderProperty: aName value: aString [
	"Apply one of the border properties: border, border-top, border-color, border-top-color, border-radius and so on. Each side has a width, a style and a color; the shorthands without -width, -style or -color set all three."

	| parts side sides values |
	(aName endsWith: 'radius') ifTrue: [ ^ self applyBorderRadius: aName value: aString ].
	parts := (aName substrings: '-') allButFirst.
	sides := 1 to: 4.
	parts ifNotEmpty: [
		side := #( 'top' 'right' 'bottom' 'left' ) indexOf: parts first.
		side > 0 ifTrue: [
			sides := side to: side.
			parts := parts allButFirst ] ].
	values := WbCssParser split: aString at: Character space.
	values ifEmpty: [ ^ self ].
	parts ifEmpty: [ ^ sides do: [ :each | self setBorderAt: each from: values ] ].
	(parts size = 1 and: [ #( 'width' 'style' 'color' ) includes: parts first ]) ifFalse: [ ^ self ].
	sides do: [ :each |
		self
			setBorder: parts first
			at: each
			to: (sides size = 1
				ifTrue: [ values first ]
				ifFalse: [ self valueFor: each in: values ]) ]
]

{ #category : 'borders' }
WbStyle >> applyBorderRadius: aName value: aString [
	"Apply border-radius, with one to four values for the corners starting at the top left and going clockwise, or the property for one corner. Elliptical corners are not supported: what follows a slash is ignored."

	| values corner |
	values := (aString copyUpTo: $/) substrings collect: [ :each | (self radiusFrom: each) ifNil: [ ^ self ] ].
	(values size between: 1 and: 4) ifFalse: [ ^ self ].
	aName = 'border-radius' ifTrue: [
		^ 1 to: 4 do: [ :each | borderRadii at: each put: (self valueFor: each in: values) ] ].
	corner := #( 'border-top-left-radius' 'border-top-right-radius' 'border-bottom-right-radius' 'border-bottom-left-radius' ) indexOf: aName.
	corner > 0 ifTrue: [ borderRadii at: corner put: values first ]
]

{ #category : 'properties' }
WbStyle >> applyBottom: aString [

	bottom := self offsetFrom: aString default: bottom
]

{ #category : 'properties' }
WbStyle >> applyBoxSizing: aString [

	borderBox := aString = 'border-box'
]

{ #category : 'properties' }
WbStyle >> applyClear: aString [

	clear := #( 'left' 'right' 'both' 'inline-start' 'inline-end' ) includes: aString
]

{ #category : 'properties' }
WbStyle >> applyClip: aString [
	"Clipping is not supported, but it is mostly used to hide content that is meant for screen readers only."

	((aString beginsWith: 'rect(') or: [ aString beginsWith: 'inset(50%' ]) ifTrue: [ display := #none ]
]

{ #category : 'properties' }
WbStyle >> applyColor: aString [

	(self class colorFrom: aString) ifNotNil: [ :aColor | color := aColor ]
]

{ #category : 'properties' }
WbStyle >> applyColumnGap: aString [

	(self lengthFrom: aString) ifNotNil: [ :length | gap := length max: 0 ]
]

{ #category : 'cascading' }
WbStyle >> applyDeclarations: declarations important: aBoolean [

	declarations do: [ :each |
		(each important = aBoolean and: [ each isVariable not ]) ifTrue: [
			self applyProperty: each property value: (self resolveVariablesIn: each value) ] ]
]

{ #category : 'properties' }
WbStyle >> applyDisplay: aString [
	"Grid containers are laid out as plain blocks, and so are flex containers with a column direction (see WbRenderer>>#renderFlex:style:)."

	aString = 'none' ifTrue: [ ^ display := #none ].
	(#( 'inline' 'inline-block' 'inline-flex' 'inline-grid' 'contents' ) includes: aString) ifTrue: [ ^ display := #inline ].
	(#( 'block' 'flow-root' 'table-row-group' 'table-header-group' 'table-footer-group' 'table-caption' ) includes: aString) ifTrue: [ ^ display := #block ].
	aString = 'flex' ifTrue: [ ^ display := #flex ].
	aString = 'grid' ifTrue: [
		^ (#( #table #tableRow #tableCell ) includes: display) ifFalse: [ display := #block ] ].
	aString = 'list-item' ifTrue: [ ^ display := #listItem ].
	(#( 'table' 'inline-table' ) includes: aString) ifTrue: [ ^ display := #table ].
	aString = 'table-row' ifTrue: [ ^ display := #tableRow ].
	aString = 'table-cell' ifTrue: [ display := #tableCell ]
]

{ #category : 'properties' }
WbStyle >> applyFlex: aString [
	"Of the flex shorthand, only the grow factor is used."

	aString = 'none' ifTrue: [ ^ flexGrow := 0 ].
	aString = 'auto' ifTrue: [ ^ flexGrow := 1 ].
	self applyFlexGrow: aString substrings first
]

{ #category : 'properties' }
WbStyle >> applyFlexDirection: aString [
	"The reverse directions are treated as the normal ones."

	(aString beginsWith: 'row') ifTrue: [ ^ flexDirection := #row ].
	(aString beginsWith: 'column') ifTrue: [ flexDirection := #column ]
]

{ #category : 'properties' }
WbStyle >> applyFlexFlow: aString [

	aString substrings do: [ :each |
		(each includesSubstring: 'wrap')
			ifTrue: [ self applyFlexWrap: each ]
			ifFalse: [ self applyFlexDirection: each ] ]
]

{ #category : 'properties' }
WbStyle >> applyFlexGrow: aString [

	(self class numberFrom: aString) ifNotNil: [ :number | flexGrow := number max: 0 ]
]

{ #category : 'properties' }
WbStyle >> applyFlexWrap: aString [

	flexWrap := aString beginsWith: 'wrap'
]

{ #category : 'properties' }
WbStyle >> applyFloat: aString [

	(#( 'left' 'inline-start' ) includes: aString) ifTrue: [ ^ float := #left ].
	(#( 'right' 'inline-end' ) includes: aString) ifTrue: [ ^ float := #right ].
	aString = 'none' ifTrue: [ float := #none ]
]

{ #category : 'properties' }
WbStyle >> applyFont: aString [
	"The font shorthand: optional style and weight, the size with an optional line height after a slash, and the families. What it leaves out gets its initial value. System font keywords (caption, menu, ...) are ignored."

	| tokens sizeIndex size |
	tokens := WbCssParser split: aString at: Character space.
	sizeIndex := tokens findFirst: [ :each | self isFontSizeToken: each ].
	(sizeIndex = 0 or: [ sizeIndex = tokens size ]) ifTrue: [ ^ self ].
	italic := false.
	fontWeight := 400.
	lineHeight := nil.
	(tokens first: sizeIndex - 1) do: [ :each |
		(#( 'italic' 'oblique' ) includes: each) ifTrue: [ italic := true ].
		((#( 'bold' 'bolder' 'lighter' ) includes: each) or: [ each allSatisfy: [ :char | char isDigit ] ]) ifTrue: [ self applyFontWeight: each ] ].
	size := tokens at: sizeIndex.
	(size includes: $/)
		ifTrue: [
			self applyFontSize: (size copyUpTo: $/).
			self applyLineHeight: (size copyAfter: $/) ]
		ifFalse: [ self applyFontSize: size ].
	self applyFontFamily: (Character space join: (tokens allButFirst: sizeIndex))
]

{ #category : 'properties' }
WbStyle >> applyFontFamily: aString [
	"Keep the list of families. Monospaced text is recognised by its first family that is either generic or a well-known monospaced font."

	| families |
	families := (WbCssParser split: aString at: $,) collect: [ :each | (WbFontFace unquote: each) asLowercase ].
	families ifEmpty: [ ^ self ].
	(families includes: 'inherit') ifTrue: [ ^ self ].
	fontFamilies := families asArray.
	monospace := (families first includesSubstring: 'mono') or: [ #( 'courier' 'courier new' 'consolas' 'menlo' 'monaco' ) includes: families first ]
]

{ #category : 'properties' }
WbStyle >> applyFontSize: aString [
	"Relative sizes refer to the font size of the parent element, whatever earlier declarations made of mine."

	| keywords |
	keywords := #( 'xx-small' 'x-small' 'small' 'medium' 'large' 'x-large' 'xx-large' ).
	(keywords includes: aString) ifTrue: [ ^ fontSize := #( 9 10 13 16 18 24 32 ) at: (keywords indexOf: aString) ].
	aString = 'smaller' ifTrue: [ ^ fontSize := parentFontSize * 0.83 ].
	aString = 'larger' ifTrue: [ ^ fontSize := parentFontSize * 1.2 ].
	(self lengthFrom: aString relativeTo: parentFontSize) ifNotNil: [ :size | fontSize := size max: 6 ]
]

{ #category : 'properties' }
WbStyle >> applyFontStyle: aString [

	italic := #( 'italic' 'oblique' ) includes: aString
]

{ #category : 'properties' }
WbStyle >> applyFontWeight: aString [
	"Bolder and lighter are relative to the weight of the parent element, as CSS defines them."

	aString = 'normal' ifTrue: [ ^ fontWeight := 400 ].
	aString = 'bold' ifTrue: [ ^ fontWeight := 700 ].
	aString = 'bolder' ifTrue: [
		^ fontWeight := parentFontWeight < 350
			ifTrue: [ 400 ]
			ifFalse: [
				parentFontWeight < 550
					ifTrue: [ 700 ]
					ifFalse: [ 900 ] ] ].
	aString = 'lighter' ifTrue: [
		^ fontWeight := parentFontWeight < 550
			ifTrue: [ 100 ]
			ifFalse: [
				parentFontWeight < 750
					ifTrue: [ 400 ]
					ifFalse: [ 700 ] ] ].
	(self class numberFrom: aString) ifNotNil: [ :number | fontWeight := number rounded min: 1000 max: 1 ]
]

{ #category : 'properties' }
WbStyle >> applyGap: aString [
	"One value for both gaps, or the row gap followed by the column gap."

	| values |
	values := aString substrings collect: [ :each | (self lengthFrom: each) ifNil: [ ^ self ] ].
	(values isEmpty or: [ values size > 2 ]) ifTrue: [ ^ self ].
	rowGap := values first max: 0.
	gap := values last max: 0
]

{ #category : 'properties' }
WbStyle >> applyHeight: aString [
	"Only heights in pixels are supported."

	aString = 'auto' ifTrue: [ ^ height := nil ].
	(aString includes: $%) ifTrue: [ ^ self ].
	(self lengthFrom: aString) ifNotNil: [ :length | height := length max: 0 ]
]

{ #category : 'properties' }
WbStyle >> applyInset: aString [
	"The shorthand for the four offsets, with the same pattern as margin."

	| values |
	values := aString substrings.
	(values size between: 1 and: 4) ifFalse: [ ^ self ].
	self applyTop: values first.
	self applyRight: (values at: 2 ifAbsent: [ values first ]).
	self applyBottom: (values at: 3 ifAbsent: [ values first ]).
	self applyLeft: (values at: 4 ifAbsent: [ values at: 2 ifAbsent: [ values first ] ])
]

{ #category : 'properties' }
WbStyle >> applyJustifyContent: aString [

	| value |
	value := aString substrings last.
	(#( 'flex-start' 'start' 'left' 'normal' 'stretch' ) includes: value) ifTrue: [ ^ justifyContent := #start ].
	(#( 'flex-end' 'end' 'right' ) includes: value) ifTrue: [ ^ justifyContent := #end ].
	value = 'center' ifTrue: [ ^ justifyContent := #center ].
	value = 'space-between' ifTrue: [ ^ justifyContent := #spaceBetween ].
	(#( 'space-around' 'space-evenly' ) includes: value) ifTrue: [ justifyContent := #spaceAround ]
]

{ #category : 'properties' }
WbStyle >> applyLeft: aString [

	left := self offsetFrom: aString default: left
]

{ #category : 'properties' }
WbStyle >> applyLineHeight: aString [
	"Remember the line height as CSS inherits it: a plain number is a factor of the font size of each element that inherits it, a length is a number of pixels. A height relative to the font size (em, %) is resolved once my font size is final, see #resolveLineHeight."

	| number |
	aString = 'normal' ifTrue: [ ^ lineHeight := nil ].
	number := (self class numberFrom: aString) ifNil: [ ^ self ].
	number < 0 ifTrue: [ ^ self ].
	(aString allSatisfy: [ :each | each isDigit or: [ '.-+' includes: each ] ]) ifTrue: [ ^ lineHeight := #factor -> number ].
	(aString endsWith: '%') ifTrue: [ ^ lineHeight := #em -> (number / 100) ].
	((aString endsWith: 'em') and: [ (aString endsWith: 'rem') not ]) ifTrue: [ ^ lineHeight := #em -> number ].
	(self lengthFrom: aString) ifNotNil: [ :length | lineHeight := length ]
]

{ #category : 'properties' }
WbStyle >> applyListStyle: aString [

	listMarker := (aString includesSubstring: 'none') not
]

{ #category : 'properties' }
WbStyle >> applyMargin: aString [

	| values |
	values := (self boxValuesFrom: aString) ifNil: [ ^ self ].
	self
		setMarginTop: values first;
		setMarginRight: values second;
		setMarginBottom: values third;
		setMarginLeft: values fourth
]

{ #category : 'properties' }
WbStyle >> applyMarginBottom: aString [

	(self boxLengthFrom: aString) ifNotNil: [ :value | self setMarginBottom: value ]
]

{ #category : 'properties' }
WbStyle >> applyMarginLeft: aString [

	(self boxLengthFrom: aString) ifNotNil: [ :value | self setMarginLeft: value ]
]

{ #category : 'properties' }
WbStyle >> applyMarginRight: aString [

	(self boxLengthFrom: aString) ifNotNil: [ :value | self setMarginRight: value ]
]

{ #category : 'properties' }
WbStyle >> applyMarginTop: aString [

	(self boxLengthFrom: aString) ifNotNil: [ :value | self setMarginTop: value ]
]

{ #category : 'properties' }
WbStyle >> applyMaxWidth: aString [

	aString = 'none' ifTrue: [ ^ maxWidth := nil ].
	(aString includes: $%) ifTrue: [ ^ self ].
	(self lengthFrom: aString) ifNotNil: [ :length | maxWidth := length max: 0 ]
]

{ #category : 'properties' }
WbStyle >> applyMinHeight: aString [

	(aString includes: $%) ifTrue: [ ^ self ].
	(self lengthFrom: aString) ifNotNil: [ :length | minHeight := length max: 0 ]
]

{ #category : 'properties' }
WbStyle >> applyOpacity: aString [
	"There is no translucency, but fully transparent elements are not shown."

	(self class numberFrom: aString) ifNotNil: [ :number | number <= 0 ifTrue: [ display := #none ] ]
]

{ #category : 'properties' }
WbStyle >> applyOverflow: aString [
	"What does not fit in a box with a height is shown anyway, unless its overflow says otherwise. There is no scrolling inside a box."

	overflowHidden := #( 'hidden' 'clip' 'auto' 'scroll' ) includes: aString substrings last
]

{ #category : 'properties' }
WbStyle >> applyPadding: aString [

	| values |
	values := (self boxValuesFrom: aString) ifNil: [ ^ self ].
	(values includes: #auto) ifTrue: [ ^ self ].
	paddingTop := values first max: 0.
	paddingRight := values second max: 0.
	paddingBottom := values third max: 0.
	paddingLeft := values fourth max: 0
]

{ #category : 'properties' }
WbStyle >> applyPaddingBottom: aString [

	(self paddingFrom: aString) ifNotNil: [ :value | paddingBottom := value ]
]

{ #category : 'properties' }
WbStyle >> applyPaddingLeft: aString [

	(self paddingFrom: aString) ifNotNil: [ :value | paddingLeft := value ]
]

{ #category : 'properties' }
WbStyle >> applyPaddingRight: aString [

	(self paddingFrom: aString) ifNotNil: [ :value | paddingRight := value ]
]

{ #category : 'properties' }
WbStyle >> applyPaddingTop: aString [

	(self paddingFrom: aString) ifNotNil: [ :value | paddingTop := value ]
]

{ #category : 'properties' }
WbStyle >> applyPosition: aString [

	(#( 'static' 'relative' 'absolute' 'fixed' 'sticky' ) includes: aString) ifTrue: [ position := aString asSymbol ]
]

{ #category : 'cascading' }
WbStyle >> applyProperty: aName value: aString [
	"Apply a declaration; ignore the properties I do not understand."

	| selector |
	aString ifEmpty: [ ^ self ].
	(aName beginsWith: 'border') ifTrue: [ ^ self applyBorderProperty: aName value: aString asLowercase ].
	selector := self class propertyAppliers at: aName ifAbsent: [ ^ self ].
	self perform: selector with: aString asLowercase
]

{ #category : 'properties' }
WbStyle >> applyRight: aString [

	right := self offsetFrom: aString default: right
]

{ #category : 'properties' }
WbStyle >> applyRowGap: aString [

	(self lengthFrom: aString) ifNotNil: [ :length | rowGap := length max: 0 ]
]

{ #category : 'cascading' }
WbStyle >> applyTag: anElement [
	"The default stylesheet."

	| tag heading |
	tag := anElement tag.
	(self class hiddenTags includes: tag) ifTrue: [ ^ display := #none ].
	(self class blockTags includes: tag) ifTrue: [ display := #block ].
	tag = 'body' ifTrue: [ ^ marginTop := marginRight := marginBottom := marginLeft := 8 ].
	heading := #( 'h1' 'h2' 'h3' 'h4' 'h5' 'h6' ) indexOf: tag.
	heading > 0 ifTrue: [
		fontSize := 16 * (#( 2 1.5 1.17 1 0.83 0.67 ) at: heading).
		fontWeight := 700.
		^ marginTop := marginBottom := fontSize * 0.67 ].
	(#( 'p' 'dl' 'figure' 'blockquote' 'pre' 'fieldset' ) includes: tag) ifTrue: [ marginTop := marginBottom := 16 ].
	(#( 'ul' 'ol' 'menu' ) includes: tag) ifTrue: [
		paddingLeft := 40.
		(anElement ancestorNamed: 'li') ifNil: [ marginTop := marginBottom := 16 ] ].
	tag = 'li' ifTrue: [ ^ display := #listItem ].
	tag = 'table' ifTrue: [ ^ display := #table ].
	tag = 'tr' ifTrue: [ ^ display := #tableRow ].
	(#( 'td' 'th' ) includes: tag) ifTrue: [
		display := #tableCell.
		self padding: 4.
		textAlign := #left.
		tag = 'th' ifTrue: [
			fontWeight := 700.
			textAlign := #center ].
		^ self ].
	(#( 'blockquote' 'dd' 'figure' ) includes: tag) ifTrue: [ marginLeft := 40 ].
	tag = 'pre' ifTrue: [
		pre := monospace := true.
		fontFamilies := #( 'monospace' ).
		^ fontSize := 13 ].
	(#( 'b' 'strong' 'dt' 'legend' 'summary' ) includes: tag) ifTrue: [ ^ fontWeight := 700 ].
	(#( 'i' 'em' 'cite' 'var' 'dfn' 'address' ) includes: tag) ifTrue: [ ^ italic := true ].
	(#( 'code' 'kbd' 'samp' 'tt' ) includes: tag) ifTrue: [
		monospace := true.
		^ fontFamilies := #( 'monospace' ) ].
	(#( 'u' 'ins' ) includes: tag) ifTrue: [ ^ underline := true ].
	(#( 's' 'strike' 'del' ) includes: tag) ifTrue: [ ^ strike := true ].
	tag = 'a' ifTrue: [
		^ (anElement attributeAt: 'href') ifNotNil: [ :target |
			href := target.
			color := self class linkColor.
			underline := true ] ].
	tag = 'small' ifTrue: [ ^ fontSize := fontSize * 0.83 ].
	tag = 'big' ifTrue: [ ^ fontSize := fontSize * 1.17 ].
	(#( 'sub' 'sup' ) includes: tag) ifTrue: [ ^ fontSize := fontSize * 0.75 ].
	tag = 'mark' ifTrue: [ ^ background := Color yellow ].
	(#( 'center' 'caption' ) includes: tag) ifTrue: [ ^ textAlign := #center ].
	tag = 'fieldset' ifTrue: [
		self applyBorderProperty: 'border' value: '1px solid gray'.
		self padding: 8 ]
]

{ #category : 'properties' }
WbStyle >> applyTextAlign: aString [

	(#( 'left' 'start' 'justify' ) includes: aString) ifTrue: [ ^ textAlign := #left ].
	(#( 'right' 'end' ) includes: aString) ifTrue: [ ^ textAlign := #right ].
	(aString endsWith: 'center') ifTrue: [ textAlign := #center ]
]

{ #category : 'properties' }
WbStyle >> applyTextDecoration: aString [

	underline := aString includesSubstring: 'underline'.
	strike := aString includesSubstring: 'line-through'
]

{ #category : 'properties' }
WbStyle >> applyTextTransform: aString [

	textTransform := (#( 'uppercase' 'lowercase' 'capitalize' ) includes: aString)
		ifTrue: [ aString asSymbol ]
		ifFalse: [ nil ]
]

{ #category : 'properties' }
WbStyle >> applyTop: aString [

	top := self offsetFrom: aString default: top
]

{ #category : 'properties' }
WbStyle >> applyVisibility: aString [

	(#( 'hidden' 'collapse' ) includes: aString) ifTrue: [ display := #none ]
]

{ #category : 'properties' }
WbStyle >> applyWhiteSpace: aString [

	pre := aString beginsWith: 'pre'
]

{ #category : 'properties' }
WbStyle >> applyWidth: aString [
	"An absolute width is treated as a maximum: a block takes all the width available up to it. A percentage is a fraction of the width available. A width of one pixel at most is a common way to hide content from sight."

	| length |
	aString = 'auto' ifTrue: [ ^ width := widthFraction := nil ].
	(aString endsWith: '%') ifTrue: [
		^ (self class numberFrom: aString) ifNotNil: [ :number |
			(number > 0 and: [ number <= 100 ]) ifTrue: [
				width := nil.
				widthFraction := number / 100 ] ] ].
	length := self lengthFrom: aString.
	length ifNil: [ ^ self ].
	length <= 1 ifTrue: [ ^ display := #none ].
	widthFraction := nil.
	width := length
]

{ #category : 'accessing' }
WbStyle >> background [

	^ background
]

{ #category : 'accessing' }
WbStyle >> background: anObject [

	background := anObject
]

{ #category : 'accessing' }
WbStyle >> bold [
	"Is my font weight bold, or bolder?"

	^ fontWeight >= 600
]

{ #category : 'accessing' }
WbStyle >> bold: anObject [

	bold := anObject
]

{ #category : 'accessing' }
WbStyle >> borderBox [

	^ borderBox
]

{ #category : 'borders' }
WbStyle >> borderColorAt: aSide [
	"Answer the color of my border on a side, or nil when there is nothing to draw there. A border without a color of its own has the color of the text."

	| borderColor |
	(self borderWidthAt: aSide) > 0 ifFalse: [ ^ nil ].
	borderColor := borderColors at: aSide.
	borderColor == #transparent ifTrue: [ ^ nil ].
	^ borderColor ifNil: [ color ]
]

{ #category : 'borders' }
WbStyle >> borderRadii [
	"Answer the radii of my top left, top right, bottom right and bottom left corners."

	^ borderRadii
]

{ #category : 'borders' }
WbStyle >> borderWidthAt: aSide [
	"Answer the width of my border on a side: 1 is the top, 2 the right, 3 the bottom and 4 the left. A border without a style has no width."

	^ (borderStyles at: aSide)
		ifTrue: [ borderWidths at: aSide ]
		ifFalse: [ 0 ]
]

{ #category : 'borders' }
WbStyle >> borderWidthFrom: aString [

	| keywords |
	keywords := #( 'thin' 'medium' 'thick' ).
	(keywords includes: aString) ifTrue: [ ^ #( 1 3 5 ) at: (keywords indexOf: aString) ].
	^ self lengthFrom: aString
]

{ #category : 'accessing' }
WbStyle >> bottom [

	^ bottom
]

{ #category : 'cascading' }
WbStyle >> boxLengthFrom: aString [
	"Answer a margin, padding or width in pixels, #auto, or nil. Percentages would be relative to the containing block and are not supported."

	aString = 'auto' ifTrue: [ ^ #auto ].
	(aString includes: $%) ifTrue: [ ^ nil ].
	^ self lengthFrom: aString
]

{ #category : 'cascading' }
WbStyle >> boxValuesFrom: aString [
	"Answer the top, right, bottom and left values of a margin or padding shorthand, or nil."

	| values |
	values := aString substrings collect: [ :each | (self boxLengthFrom: each) ifNil: [ ^ nil ] ].
	values size = 1 ifTrue: [ ^ { values first. values first. values first. values first } ].
	values size = 2 ifTrue: [ ^ { values first. values second. values first. values second } ].
	values size = 3 ifTrue: [ ^ { values first. values second. values third. values second } ].
	values size = 4 ifTrue: [ ^ values ].
	^ nil
]

{ #category : 'cascading' }
WbStyle >> childStyleFor: anElement [

	^ self childStyleFor: anElement sheet: nil
]

{ #category : 'cascading' }
WbStyle >> childStyleFor: anElement sheet: aStyleSheet [
	"Answer the style of anElement, given that I am the style of its parent. See the class comment for the order of the cascade."

	| style lists |
	style := self copy.
	style
		setParentFontSize: fontSize;
		resetNonInherited;
		applyTag: anElement;
		applyAttributes: anElement.
	lists := aStyleSheet
		ifNil: [ OrderedCollection new ]
		ifNotNil: [ (aStyleSheet rulesFor: anElement) collect: [ :each | each declarations ] ].
	(anElement attributeAt: 'style') ifNotNil: [ :value | lists add: (WbCssParser declarationsFrom: value) ].
	lists ifEmpty: [ ^ style resolveLineHeight; yourself ].
	style defineVariablesFrom: lists.
	lists do: [ :each | style applyDeclarations: each important: false ].
	lists do: [ :each | style applyDeclarations: each important: true ].
	style resolveLineHeight.
	^ style
]

{ #category : 'accessing' }
WbStyle >> clear [

	^ clear
]

{ #category : 'accessing' }
WbStyle >> color [

	^ color
]

{ #category : 'accessing' }
WbStyle >> color: anObject [

	color := anObject
]

{ #category : 'cascading' }
WbStyle >> defineVariablesFrom: declarationLists [
	"Custom properties must be known before the declarations using them are applied, wherever they are defined. They are inherited: my dictionary is shared with my parent style until I define one myself."

	| copied |
	copied := false.
	#( false true ) do: [ :important |
		declarationLists do: [ :declarations |
			declarations do: [ :each |
				(each isVariable and: [ each important = important ]) ifTrue: [
					copied ifFalse: [
						variables := variables copy.
						copied := true ].
					variables at: each property put: each value ] ] ] ]
]

{ #category : 'accessing' }
WbStyle >> display [

	^ display
]

{ #category : 'accessing' }
WbStyle >> display: anObject [

	display := anObject
]

{ #category : 'accessing' }
WbStyle >> flexDirection [

	^ flexDirection
]

{ #category : 'accessing' }
WbStyle >> flexGrow [

	^ flexGrow
]

{ #category : 'accessing' }
WbStyle >> flexWrap [

	^ flexWrap
]

{ #category : 'accessing' }
WbStyle >> float [

	^ float
]

{ #category : 'accessing' }
WbStyle >> fontFamilies [
	"Answer the font families in order of preference, as names in lowercase without quotes; the generic families are among them."

	^ fontFamilies
]

{ #category : 'accessing' }
WbStyle >> fontSize [

	^ fontSize
]

{ #category : 'accessing' }
WbStyle >> fontSize: anObject [

	fontSize := anObject
]

{ #category : 'accessing' }
WbStyle >> fontWeight [

	^ fontWeight
]

{ #category : 'accessing' }
WbStyle >> gap [

	^ gap
]

{ #category : 'testing' }
WbStyle >> hasPadding [

	^ paddingTop + paddingRight + paddingBottom + paddingLeft > 0
]

{ #category : 'borders' }
WbStyle >> hasRoundedCorners [

	^ borderRadii anySatisfy: [ :each | each > 0 ]
]

{ #category : 'accessing' }
WbStyle >> height [

	^ height
]

{ #category : 'accessing' }
WbStyle >> href [

	^ href
]

{ #category : 'accessing' }
WbStyle >> href: anObject [

	href := anObject
]

{ #category : 'initialization' }
WbStyle >> initialize [

	super initialize.
	fontSize := parentFontSize := 16.
	fontWeight := parentFontWeight := 400.
	fontFamilies := #( 'sans-serif' ).
	italic := monospace := underline := strike := pre := false.
	color := Color black.
	textAlign := #left.
	listMarker := true.
	variables := Dictionary new.
	self resetNonInherited.
	display := #block
]

{ #category : 'testing' }
WbStyle >> isAbsolute [
	"Am I taken out of the flow and placed by my offsets? An absolutely positioned element without any offset stays where it would be in the flow, and is treated as part of it."

	^ (#( #absolute #fixed ) includes: position) and: [ self offsets anySatisfy: [ :each | each notNil ] ]
]

{ #category : 'testing' }
WbStyle >> isCentered [
	"Both horizontal margins are auto."

	^ marginLeftAuto and: [ marginRightAuto ]
]

{ #category : 'testing' }
WbStyle >> isFlexRow [
	"Am I a flex container that lays out its items horizontally?"

	^ display = #flex and: [ flexDirection = #row ]
]

{ #category : 'testing' }
WbStyle >> isFloating [
	"Absolutely positioned elements do not float."

	^ float ~= #none and: [ self isAbsolute not ]
]

{ #category : 'properties' }
WbStyle >> isFontSizeToken: aString [
	"Does a token of the font shorthand give the font size? Unlike a weight, a size has a unit (or is 0), or is a keyword."

	(#( 'xx-small' 'x-small' 'small' 'medium' 'large' 'x-large' 'xx-large' 'smaller' 'larger' ) includes: (aString copyUpTo: $/)) ifTrue: [ ^ true ].
	aString isEmpty ifTrue: [ ^ false ].
	(aString first isDigit or: [ aString first = $. ]) ifFalse: [ ^ false ].
	^ (aString includes: $/) or: [ (aString anySatisfy: [ :each | each isLetter or: [ each = $% ] ]) or: [ aString = '0' ] ]
]

{ #category : 'testing' }
WbStyle >> isHidden [

	^ display = #none
]

{ #category : 'testing' }
WbStyle >> isInline [

	^ display = #inline
]

{ #category : 'testing' }
WbStyle >> isPositioned [
	"Am I the containing block of my absolutely positioned descendants?"

	^ position ~= #static
]

{ #category : 'accessing' }
WbStyle >> italic [

	^ italic
]

{ #category : 'accessing' }
WbStyle >> italic: anObject [

	italic := anObject
]

{ #category : 'accessing' }
WbStyle >> justifyContent [

	^ justifyContent
]

{ #category : 'accessing' }
WbStyle >> left [

	^ left
]

{ #category : 'cascading' }
WbStyle >> lengthFrom: aString [
	"Answer a CSS length in pixels, or nil. Font-relative units are resolved against my font size."

	^ self lengthFrom: aString relativeTo: fontSize
]

{ #category : 'cascading' }
WbStyle >> lengthFrom: aString relativeTo: aFontSize [
	"Answer a CSS length in pixels, or nil when it is not a number with a unit I know (viewport units, calc() and keywords, for instance)."

	| number unit |
	number := (self class numberFrom: aString) ifNil: [ ^ nil ].
	unit := aString asLowercase select: [ :each | each isLetter or: [ each = $% ] ].
	(unit isEmpty or: [ unit = 'px' ]) ifTrue: [ ^ number ].
	unit = 'em' ifTrue: [ ^ number * aFontSize ].
	unit = 'rem' ifTrue: [ ^ number * 16 ].
	unit = '%' ifTrue: [ ^ number * aFontSize / 100 ].
	unit = 'pt' ifTrue: [ ^ number * 4 / 3 ].
	(unit = 'ex' or: [ unit = 'ch' ]) ifTrue: [ ^ number * aFontSize / 2 ].
	^ nil
]

{ #category : 'accessing' }
WbStyle >> lineHeight [
	"Answer the height of my lines in pixels, or nil for the natural height of the font."

	lineHeight ifNil: [ ^ nil ].
	^ (lineHeight isKindOf: Association)
		ifTrue: [ lineHeight value * fontSize ]
		ifFalse: [ lineHeight ]
]

{ #category : 'accessing' }
WbStyle >> listMarker [

	^ listMarker
]

{ #category : 'accessing' }
WbStyle >> listMarker: anObject [

	listMarker := anObject
]

{ #category : 'accessing' }
WbStyle >> marginBottom [
	"Can be negative."

	^ marginBottom
]

{ #category : 'accessing' }
WbStyle >> marginBottom: anObject [

	marginBottom := anObject
]

{ #category : 'accessing' }
WbStyle >> marginLeft [
	"Can be negative."

	^ marginLeft
]

{ #category : 'accessing' }
WbStyle >> marginLeft: anObject [

	marginLeft := anObject
]

{ #category : 'accessing' }
WbStyle >> marginLeftAuto [

	^ marginLeftAuto
]

{ #category : 'accessing' }
WbStyle >> marginRight [
	"Can be negative."

	^ marginRight
]

{ #category : 'accessing' }
WbStyle >> marginRight: anObject [

	marginRight := anObject
]

{ #category : 'accessing' }
WbStyle >> marginRightAuto [

	^ marginRightAuto
]

{ #category : 'accessing' }
WbStyle >> marginTop [
	"Can be negative."

	^ marginTop
]

{ #category : 'accessing' }
WbStyle >> marginTop: anObject [

	marginTop := anObject
]

{ #category : 'accessing' }
WbStyle >> margins [
	"Answer my top, right, bottom and left margins."

	^ { marginTop. marginRight. marginBottom. marginLeft }
]

{ #category : 'accessing' }
WbStyle >> maxWidth [

	^ maxWidth
]

{ #category : 'accessing' }
WbStyle >> maxWidth: anObject [

	maxWidth := anObject
]

{ #category : 'accessing' }
WbStyle >> minHeight [

	^ minHeight
]

{ #category : 'accessing' }
WbStyle >> monospace [

	^ monospace
]

{ #category : 'accessing' }
WbStyle >> monospace: anObject [

	monospace := anObject
]

{ #category : 'properties' }
WbStyle >> offsetFrom: aString default: anOffset [
	"Answer the offset denoted by aString, or anOffset when it is not understood."

	aString = 'auto' ifTrue: [ ^ nil ].
	(aString endsWith: '%') ifTrue: [
		^ (self class numberFrom: aString)
			ifNil: [ anOffset ]
			ifNotNil: [ :number | #percent -> number ] ].
	^ (self lengthFrom: aString) ifNil: [ anOffset ]
]

{ #category : 'accessing' }
WbStyle >> offsets [
	"Answer my top, right, bottom and left offsets. Each is nil (auto), a number of pixels, or an association from #percent to a percentage of the containing block."

	^ { top. right. bottom. left }
]

{ #category : 'accessing' }
WbStyle >> overflowHidden [

	^ overflowHidden
]

{ #category : 'accessing' }
WbStyle >> padding: aNumber [

	paddingTop := paddingRight := paddingBottom := paddingLeft := aNumber
]

{ #category : 'accessing' }
WbStyle >> paddingBottom [

	^ paddingBottom
]

{ #category : 'accessing' }
WbStyle >> paddingBottom: anObject [

	paddingBottom := anObject
]

{ #category : 'properties' }
WbStyle >> paddingFrom: aString [

	| value |
	value := self boxLengthFrom: aString.
	^ value isNumber
		ifTrue: [ value max: 0 ]
		ifFalse: [ nil ]
]

{ #category : 'accessing' }
WbStyle >> paddingLeft [

	^ paddingLeft
]

{ #category : 'accessing' }
WbStyle >> paddingLeft: anObject [

	paddingLeft := anObject
]

{ #category : 'accessing' }
WbStyle >> paddingRight [

	^ paddingRight
]

{ #category : 'accessing' }
WbStyle >> paddingRight: anObject [

	paddingRight := anObject
]

{ #category : 'accessing' }
WbStyle >> paddingTop [

	^ paddingTop
]

{ #category : 'accessing' }
WbStyle >> paddingTop: anObject [

	paddingTop := anObject
]

{ #category : 'accessing' }
WbStyle >> position [

	^ position
]

{ #category : 'accessing' }
WbStyle >> pre [

	^ pre
]

{ #category : 'accessing' }
WbStyle >> pre: anObject [

	pre := anObject
]

{ #category : 'borders' }
WbStyle >> radiusFrom: aString [
	"Answer a corner radius in pixels, or nil. A percentage is of the size of the box, which is not known here: it is turned into a radius large enough to be cut down to half that size when it is 50% or more."

	(aString endsWith: '%') ifTrue: [ ^ (self class numberFrom: aString) ifNotNil: [ :number | (number max: 0) * 200 ] ].
	^ (self lengthFrom: aString) ifNotNil: [ :length | length max: 0 ]
]

{ #category : 'cascading' }
WbStyle >> resetNonInherited [

	display := #inline.
	background := width := widthFraction := maxWidth := height := minHeight := nil.
	borderWidths := Array new: 4 withAll: 3.
	borderStyles := Array new: 4 withAll: false.
	borderColors := Array new: 4.
	borderRadii := Array new: 4 withAll: 0.
	borderBox := clear := overflowHidden := false.
	float := #none.
	position := #static.
	top := right := bottom := left := nil.
	marginTop := marginRight := marginBottom := marginLeft := 0.
	paddingTop := paddingRight := paddingBottom := paddingLeft := 0.
	marginLeftAuto := marginRightAuto := false.
	flexDirection := #row.
	flexWrap := false.
	justifyContent := #start.
	alignItems := #stretch.
	gap := rowGap := flexGrow := 0
]

{ #category : 'cascading' }
WbStyle >> resolveLineHeight [
	"A line height relative to my font size becomes a number of pixels, which is what my descendants inherit."

	(lineHeight isKindOf: Association) ifFalse: [ ^ self ].
	lineHeight key = #em ifTrue: [ lineHeight := lineHeight value * fontSize ]
]

{ #category : 'cascading' }
WbStyle >> resolveVariablesIn: aString [
	"Answer aString with its var() references replaced."

	| result count |
	result := aString.
	count := 0.
	[ count < 20 and: [ result includesSubstring: 'var(' ] ] whileTrue: [
		result := self substituteFirstVariableIn: result.
		count := count + 1 ].
	^ result
]

{ #category : 'accessing' }
WbStyle >> right [

	^ right
]

{ #category : 'accessing' }
WbStyle >> rowGap [

	^ rowGap
]

{ #category : 'borders' }
WbStyle >> setBorder: aKind at: aSide to: aString [
	"Set the width, style or color of my border on a side. Answer whether aString was understood as such."

	aKind = 'style' ifTrue: [
		(#( 'none' 'hidden' ) includes: aString) ifTrue: [
			borderStyles at: aSide put: false.
			^ true ].
		(#( 'solid' 'dashed' 'dotted' 'double' 'groove' 'ridge' 'inset' 'outset' ) includes: aString) ifFalse: [ ^ false ].
		borderStyles at: aSide put: true.
		^ true ].
	aKind = 'width' ifTrue: [
		^ (self borderWidthFrom: aString)
			ifNil: [ false ]
			ifNotNil: [ :number |
				borderWidths at: aSide put: (number min: 20 max: 0).
				true ] ].
	aString = 'transparent' ifTrue: [
		borderColors at: aSide put: #transparent.
		^ true ].
	aString = 'currentcolor' ifTrue: [
		borderColors at: aSide put: nil.
		^ true ].
	^ (self class colorFrom: aString)
		ifNil: [ false ]
		ifNotNil: [ :aColor |
			borderColors at: aSide put: aColor.
			true ]
]

{ #category : 'borders' }
WbStyle >> setBorderAt: aSide from: values [
	"A shorthand with a width, a style and a color in any order. What is left out gets its initial value."

	borderWidths at: aSide put: 3.
	borderStyles at: aSide put: false.
	borderColors at: aSide put: nil.
	values do: [ :each |
		#( 'style' 'width' 'color' )
			detect: [ :kind | self setBorder: kind at: aSide to: each ]
			ifNone: [ nil ] ]
]

{ #category : 'properties' }
WbStyle >> setMarginBottom: aNumberOrAuto [

	marginBottom := aNumberOrAuto == #auto
		ifTrue: [ 0 ]
		ifFalse: [ aNumberOrAuto ]
]

{ #category : 'properties' }
WbStyle >> setMarginLeft: aNumberOrAuto [

	marginLeftAuto := aNumberOrAuto == #auto.
	marginLeft := marginLeftAuto
		ifTrue: [ 0 ]
		ifFalse: [ aNumberOrAuto ]
]

{ #category : 'properties' }
WbStyle >> setMarginRight: aNumberOrAuto [

	marginRightAuto := aNumberOrAuto == #auto.
	marginRight := marginRightAuto
		ifTrue: [ 0 ]
		ifFalse: [ aNumberOrAuto ]
]

{ #category : 'properties' }
WbStyle >> setMarginTop: aNumberOrAuto [
	"Auto is not supported in the vertical direction."

	marginTop := aNumberOrAuto == #auto
		ifTrue: [ 0 ]
		ifFalse: [ aNumberOrAuto ]
]

{ #category : 'cascading' }
WbStyle >> setParentFontSize: aNumber [
	"I am a copy of the style of my parent: remember its font size and weight, to which relative values refer."

	parentFontSize := aNumber.
	parentFontWeight := fontWeight
]

{ #category : 'accessing' }
WbStyle >> strike [

	^ strike
]

{ #category : 'accessing' }
WbStyle >> strike: anObject [

	strike := anObject
]

{ #category : 'cascading' }
WbStyle >> substituteFirstVariableIn: aString [
	"Replace the first var(--name, fallback) by the value of the custom property, by the fallback, or by nothing."

	| start in depth argument comma name fallback |
	start := aString findString: 'var('.
	in := ReadStream on: aString.
	in position: start + 3.
	depth := 1.
	argument := String streamContents: [ :out |
		[ in atEnd or: [ depth = 0 ] ] whileFalse: [
			| char |
			char := in next.
			char = $( ifTrue: [ depth := depth + 1 ].
			char = $) ifTrue: [ depth := depth - 1 ].
			depth > 0 ifTrue: [ out nextPut: char ] ] ].
	comma := argument indexOf: $,.
	name := (comma = 0
		ifTrue: [ argument ]
		ifFalse: [ argument first: comma - 1 ]) trimBoth.
	fallback := comma = 0
		ifTrue: [ String new ]
		ifFalse: [ (argument allButFirst: comma) trimBoth ].
	^ (aString first: start - 1) , (variables at: name ifAbsent: [ fallback ]) , in upToEnd
]

{ #category : 'accessing' }
WbStyle >> textAlign [

	^ textAlign
]

{ #category : 'accessing' }
WbStyle >> textAlign: anObject [

	textAlign := anObject
]

{ #category : 'accessing' }
WbStyle >> textTransform [

	^ textTransform
]

{ #category : 'accessing' }
WbStyle >> textTransform: anObject [

	textTransform := anObject
]

{ #category : 'accessing' }
WbStyle >> top [

	^ top
]

{ #category : 'accessing' }
WbStyle >> underline [

	^ underline
]

{ #category : 'accessing' }
WbStyle >> underline: anObject [

	underline := anObject
]

{ #category : 'borders' }
WbStyle >> uniformBorder [
	"Answer an association of the color and the width of my border when it is visible and the same on all four sides, or nil."

	| borderColor borderWidth |
	borderColor := (self borderColorAt: 1) ifNil: [ ^ nil ].
	borderWidth := self borderWidthAt: 1.
	2 to: 4 do: [ :each |
		((self borderColorAt: each) = borderColor and: [ (self borderWidthAt: each) = borderWidth ]) ifFalse: [ ^ nil ] ].
	^ borderColor -> borderWidth
]

{ #category : 'borders' }
WbStyle >> valueFor: aSide in: values [
	"Answer the value for a side from the one to four values of a shorthand for all sides, with the same pattern as margin."

	values size = 1 ifTrue: [ ^ values first ].
	values size = 2 ifTrue: [ ^ values at: (#( 1 2 1 2 ) at: aSide) ].
	values size = 3 ifTrue: [ ^ values at: (#( 1 2 3 2 ) at: aSide) ].
	^ values at: aSide
]

{ #category : 'accessing' }
WbStyle >> width [

	^ width
]

{ #category : 'accessing' }
WbStyle >> widthFraction [

	^ widthFraction
]

{ #category : 'accessing' }
WbStyle >> widthFraction: aNumber [

	widthFraction := aNumber
]
