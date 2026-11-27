"
I am a style rule: a list of WbCssSelectors and the WbCssDeclarations that apply to the elements they match. My order is my position in the stylesheet.
"
Class {
	#name : 'WbCssRule',
	#superclass : 'Object',
	#instVars : [
		'selectors',
		'declarations',
		'order'
	],
	#category : 'WbBrowser-CSS',
	#package : 'WbBrowser',
	#tag : 'CSS'
}

{ #category : 'instance creation' }
WbCssRule class >> selectors: selectors declarations: declarations [

	^ self new setSelectors: selectors declarations: declarations
]

{ #category : 'accessing' }
WbCssRule >> declarations [

	^ declarations
]

{ #category : 'accessing' }
WbCssRule >> order [

	^ order
]

{ #category : 'accessing' }
WbCssRule >> order: anInteger [

	order := anInteger
]

{ #category : 'printing' }
WbCssRule >> printOn: aStream [

	selectors do: [ :each | aStream print: each ] separatedBy: [ aStream << ', ' ].
	aStream << ' { '.
	declarations do: [ :each | aStream print: each ] separatedBy: [ aStream << '; ' ].
	aStream << ' }'
]

{ #category : 'accessing' }
WbCssRule >> selectors [

	^ selectors
]

{ #category : 'initialization' }
WbCssRule >> setSelectors: aCollection declarations: anotherCollection [

	selectors := aCollection.
	declarations := anotherCollection
]
