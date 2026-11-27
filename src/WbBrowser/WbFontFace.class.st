"
I am a font declared by an @font-face rule: the family name the stylesheet gives it, its weight (a number) and style, and the URLs it can be loaded from, each with its format if the rule says so. Once loaded I hold the bytes of the font file.
"
Class {
	#name : 'WbFontFace',
	#superclass : 'Object',
	#instVars : [
		'family',
		'weight',
		'italic',
		'sources',
		'bytes'
	],
	#category : 'WbBrowser-Fonts',
	#package : 'WbBrowser',
	#tag : 'Fonts'
}

{ #category : 'instance creation' }
WbFontFace class >> declarations: declarations baseUrl: aUrl [
	"Answer the font face described by the declarations of an @font-face rule, or nil when it has no family or no source. Relative URLs are resolved against the URL of the stylesheet."

	| face |
	face := self new.
	declarations do: [ :each |
		each property = 'font-family' ifTrue: [ face family: (self unquote: each value) ].
		each property = 'font-weight' ifTrue: [ face weight: (self weightFrom: each value) ].
		each property = 'font-style' ifTrue: [ face italic: (each value asLowercase beginsWith: 'italic') | (each value asLowercase beginsWith: 'oblique') ].
		each property = 'src' ifTrue: [ face sources: (self sourcesFrom: each value baseUrl: aUrl) ] ].
	(face family isEmptyOrNil or: [ face sources isEmpty ]) ifTrue: [ ^ nil ].
	^ face
]

{ #category : 'parsing' }
WbFontFace class >> sourcesFrom: aString baseUrl: aUrl [
	"Answer the URLs of an src descriptor, each associated with its format or nil, in order of preference. Local fonts are left out."

	| result |
	result := OrderedCollection new.
	(WbCssParser split: aString at: $,) do: [ :each |
		| index reference format url |
		index := each asLowercase findString: 'url('.
		index > 0 ifTrue: [
			reference := self unquote: (((each allButFirst: index + 3) copyUpTo: $)) ).
			index := each asLowercase findString: 'format('.
			format := index > 0 ifTrue: [ (self unquote: ((each allButFirst: index + 6) copyUpTo: $))) asLowercase ].
			url := [ aUrl ifNil: [ reference asZnUrl ] ifNotNil: [ aUrl asZnUrl withRelativeReference: reference ] ]
				on: Error
				do: [ nil ].
			url ifNotNil: [ result add: url -> format ] ] ].
	^ result asArray
]

{ #category : 'parsing' }
WbFontFace class >> unquote: aString [

	| value |
	value := aString trimBoth.
	(value size >= 2 and: [ ('"''' includes: value first) and: [ value last = value first ] ]) ifTrue: [ value := value copyFrom: 2 to: value size - 1 ].
	^ value
]

{ #category : 'parsing' }
WbFontFace class >> weightFrom: aString [
	"The weight of a face; for a range (variable fonts), its lower end."

	| value |
	value := aString trimBoth asLowercase.
	value = 'bold' ifTrue: [ ^ 700 ].
	value = 'normal' ifTrue: [ ^ 400 ].
	^ ((WbStyle numberFrom: value) ifNil: [ 400 ]) rounded
]

{ #category : 'accessing' }
WbFontFace >> bytes [

	^ bytes
]

{ #category : 'accessing' }
WbFontFace >> bytes: anObject [

	bytes := anObject
]

{ #category : 'accessing' }
WbFontFace >> family [

	^ family
]

{ #category : 'accessing' }
WbFontFace >> family: anObject [

	family := anObject
]

{ #category : 'initialization' }
WbFontFace >> initialize [

	super initialize.
	weight := 400.
	italic := false.
	sources := #(  )
]

{ #category : 'testing' }
WbFontFace >> isLoaded [

	^ bytes notNil
]

{ #category : 'accessing' }
WbFontFace >> italic [

	^ italic
]

{ #category : 'accessing' }
WbFontFace >> italic: aBoolean [

	italic := aBoolean
]

{ #category : 'printing' }
WbFontFace >> printOn: aStream [

	aStream << '@font-face ' << family printString << ' ' << weight printString.
	italic ifTrue: [ aStream << ' italic' ]
]

{ #category : 'accessing' }
WbFontFace >> sources [

	^ sources
]

{ #category : 'accessing' }
WbFontFace >> sources: anObject [

	sources := anObject
]

{ #category : 'accessing' }
WbFontFace >> weight [

	^ weight
]

{ #category : 'accessing' }
WbFontFace >> weight: anObject [

	weight := anObject
]
