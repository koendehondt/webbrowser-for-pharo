"
I am a run of character data in the document tree. My text is kept verbatim (entities decoded, whitespace not collapsed); collapsing is the job of the renderer.
"
Class {
	#name : 'WbText',
	#superclass : 'WbNode',
	#instVars : [
		'text'
	],
	#category : 'WbBrowser-DOM',
	#package : 'WbBrowser',
	#tag : 'DOM'
}

{ #category : 'instance creation' }
WbText class >> text: aString [

	^ self new text: aString
]

{ #category : 'testing' }
WbText >> isText [

	^ true
]

{ #category : 'printing' }
WbText >> printOn: aStream [

	aStream << '#text ' << text printString
]

{ #category : 'accessing' }
WbText >> text [

	^ text
]

{ #category : 'accessing' }
WbText >> text: aString [

	text := aString
]

{ #category : 'accessing' }
WbText >> textContent [

	^ text
]
