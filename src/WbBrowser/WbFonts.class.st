"
I know which fonts there are, and I register the fonts that pages load with @font-face rules (WbFontFace) with the font manager of Alexandrie, under the family name of the stylesheet and with the weight and style that the rule declares.

I also answer which installed face to use for a list of CSS font families, a weight and a style, following the font matching of CSS: the first family that is available, and in that family the closest weight.

Downloaded font files are kept for as long as the image runs. WOFF2 files are not supported by the FreeType library of the VM: sources in that format are skipped.
"
Class {
	#name : 'WbFonts',
	#superclass : 'Object',
	#classVars : [
		'Downloads'
	],
	#category : 'WbBrowser-Fonts',
	#package : 'WbBrowser',
	#tag : 'Fonts'
}

{ #category : 'constants' }
WbFonts class >> aeWeightFor: aNumber [
	"Answer the AeFontWeight for a CSS weight."

	| selectors |
	selectors := #( #thin #extraLight #light #normal #medium #semiBold #bold #extraBold #black ).
	^ AeFontWeight perform: (selectors at: ((aNumber / 100) rounded min: 9 max: 1))
]

{ #category : 'matching' }
WbFonts class >> closestWeightTo: aWeight among: weights [
	"The CSS font matching algorithm for weights."

	| lighter heavier |
	(weights includes: aWeight) ifTrue: [ ^ aWeight ].
	lighter := (weights select: [ :each | each < aWeight ]) asSortedCollection: [ :a :b | a > b ].
	heavier := (weights select: [ :each | each > aWeight ]) asSortedCollection.
	(aWeight between: 400 and: 500) ifTrue: [
		(heavier detect: [ :each | each <= 500 ] ifNone: [ nil ]) ifNotNil: [ :each | ^ each ].
		^ lighter ifEmpty: [ heavier first ] ifNotEmpty: [ lighter first ] ].
	aWeight < 400 ifTrue: [ ^ lighter ifEmpty: [ heavier first ] ifNotEmpty: [ lighter first ] ].
	^ heavier ifEmpty: [ lighter first ] ifNotEmpty: [ heavier first ]
]

{ #category : 'loading' }
WbFonts class >> containsFace: aByteArray [
	"Can FreeType read a face from aByteArray?"

	| found |
	found := false.
	[ self manager freetypeLibrary fastReadFacesOnMemory: aByteArray do: [ :face :index | found := true ] ]
		on: Error
		do: [ ^ false ].
	^ found
]

{ #category : 'matching' }
WbFonts class >> familyNameFor: aCssFamily [
	"Answer the name of an available family for a CSS family name, or nil."

	| name |
	name := (WbFontFace unquote: aCssFamily) asLowercase.
	self genericFamilies at: name ifPresent: [ :generic | ^ generic ].
	^ (self manager entriesByFamilyName at: name ifAbsent: [ ^ nil ]) anyOne familyName
]

{ #category : 'matching' }
WbFonts class >> fontFor: families weight: aWeight italic: aBoolean [
	"Answer an array with the family name, the weight and whether to ask for italics, for the first of the CSS families that is available, or else for the default font."

	| name entries candidates slant weights chosen |
	name := families
		detect: [ :each | (self familyNameFor: each) notNil ]
		ifFound: [ :each | self familyNameFor: each ]
		ifNone: [ 'Source Sans Pro' ].
	entries := (self manager entriesByFamilyName at: name asLowercase ifAbsent: [ ^ { name. aWeight. aBoolean } ]) values.
	slant := aBoolean
		ifTrue: [ AeFontSlant italic ]
		ifFalse: [ AeFontSlant normal ].
	candidates := entries select: [ :each | each slantWeightStretch first = slant ].
	candidates ifEmpty: [
		candidates := entries select: [ :each | each slantWeightStretch first = AeFontSlant normal ].
		slant := AeFontSlant normal ].
	candidates ifEmpty: [ ^ { name. aWeight. aBoolean } ].
	weights := (candidates collect: [ :each | each slantWeightStretch second value ]) asSet asArray.
	chosen := self closestWeightTo: aWeight among: weights.
	^ { name. chosen. slant = AeFontSlant italic }
]

{ #category : 'constants' }
WbFonts class >> genericFamilies [
	"The generic CSS families and the fonts that stand for them."

	^ Dictionary new
		at: 'sans-serif' put: 'Source Sans Pro';
		at: 'system-ui' put: 'Source Sans Pro';
		at: '-apple-system' put: 'Source Sans Pro';
		at: 'blinkmacsystemfont' put: 'Source Sans Pro';
		at: 'ui-sans-serif' put: 'Source Sans Pro';
		at: 'serif' put: 'Inria Serif';
		at: 'ui-serif' put: 'Inria Serif';
		at: 'monospace' put: 'Source Code Pro';
		at: 'ui-monospace' put: 'Source Code Pro';
		yourself
]

{ #category : 'loading' }
WbFonts class >> load: aFontFace with: aClientBlock [
	"Fetch the font file of aFontFace, trying its sources in order, and keep its bytes. aClientBlock answers a new ZnClient. Runs in a background process."

	aFontFace isLoaded ifTrue: [ ^ self ].
	Downloads ifNil: [ Downloads := Dictionary new ].
	aFontFace sources do: [ :each |
		| key bytes |
		key := each key asString.
		(each value = 'woff2' or: [ key asLowercase endsWith: '.woff2' ]) ifFalse: [
			bytes := Downloads at: key ifAbsent: [
				Downloads at: key put: ([
					| client |
					client := aClientBlock value.
					client url: each key.
					client get.
					(client isSuccess and: [ client response contents isString not ])
						ifTrue: [ client response contents asByteArray ]
						ifFalse: [ #failed ] ]
						on: Error
						do: [ #failed ]) ].
			(bytes ~~ #failed and: [ self containsFace: bytes ]) ifTrue: [ ^ aFontFace bytes: bytes ] ] ]
]

{ #category : 'accessing' }
WbFonts class >> manager [

	^ AeFontManager globalInstance
]

{ #category : 'constants' }
WbFonts class >> monospaceFamily [

	^ 'Source Code Pro'
]

{ #category : 'registering' }
WbFonts class >> register: aFontFace [
	"Make a loaded font face available to text attributes, under the family name of the stylesheet. A face with the same family, weight and style that is already known is kept."

	| entries slant weight |
	aFontFace isLoaded ifFalse: [ ^ self ].
	slant := aFontFace italic
		ifTrue: [ AeFontSlant italic ]
		ifFalse: [ AeFontSlant normal ].
	weight := self aeWeightFor: aFontFace weight.
	entries := self manager entriesByFamilyName at: aFontFace family asLowercase ifAbsentPut: [ Dictionary new ].
	(entries includesKey: { slant. weight. AeFontStretch normal }) ifTrue: [ ^ self ].
	self manager freetypeLibrary
		fastReadFacesOnMemory: aFontFace bytes
		do: [ :face :index |
			| entry |
			index = 0 ifTrue: [
				entry := AeMemoryFaceEntry new
					bytes: aFontFace bytes;
					index: index;
					familyName: aFontFace family;
					styleName: String new;
					slant: slant;
					weight: weight;
					stretch: AeFontStretch normal;
					yourself.
				entries at: entry slantWeightStretch put: entry ] ]
]
