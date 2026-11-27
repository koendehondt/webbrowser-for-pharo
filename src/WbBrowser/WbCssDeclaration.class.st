"
I am a CSS declaration: a property name (lowercase, except for custom properties), its value as written, and whether it was marked !important.
"
Class {
	#name : 'WbCssDeclaration',
	#superclass : 'Object',
	#instVars : [
		'property',
		'value',
		'important'
	],
	#category : 'WbBrowser-CSS',
	#package : 'WbBrowser',
	#tag : 'CSS'
}

{ #category : 'instance creation' }
WbCssDeclaration class >> property: aName value: aString important: aBoolean [

	^ self new
		setProperty: aName
		value: aString
		important: aBoolean
]

{ #category : 'testing' }
WbCssDeclaration >> important [

	^ important
]

{ #category : 'testing' }
WbCssDeclaration >> isVariable [
	"Custom properties are named --something."

	^ property beginsWith: '--'
]

{ #category : 'printing' }
WbCssDeclaration >> printOn: aStream [

	aStream << property << ': ' << value.
	important ifTrue: [ aStream << ' !important' ]
]

{ #category : 'accessing' }
WbCssDeclaration >> property [

	^ property
]

{ #category : 'initialization' }
WbCssDeclaration >> setProperty: aName value: aString important: aBoolean [

	property := aName.
	value := aString.
	important := aBoolean
]

{ #category : 'accessing' }
WbCssDeclaration >> value [

	^ value
]
