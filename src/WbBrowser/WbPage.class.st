"
I am a page as kept in the history of a WbBrowser: HTML source and the URL it came from (nil for HTML that was handed to the browser directly). Once prepared by the browser, I also hold the parsed document and its stylesheet.
"
Class {
	#name : 'WbPage',
	#superclass : 'Object',
	#instVars : [
		'url',
		'html',
		'document',
		'styleSheet'
	],
	#category : 'WbBrowser-UI',
	#package : 'WbBrowser',
	#tag : 'UI'
}

{ #category : 'instance creation' }
WbPage class >> url: aUrl html: aString [

	^ self new
		url: aUrl;
		html: aString;
		yourself
]

{ #category : 'accessing' }
WbPage >> document [

	^ document
]

{ #category : 'accessing' }
WbPage >> document: anObject [

	document := anObject
]

{ #category : 'accessing' }
WbPage >> html [

	^ html
]

{ #category : 'accessing' }
WbPage >> html: anObject [

	html := anObject
]

{ #category : 'testing' }
WbPage >> isPrepared [

	^ document notNil
]

{ #category : 'accessing' }
WbPage >> styleSheet [

	^ styleSheet
]

{ #category : 'accessing' }
WbPage >> styleSheet: anObject [

	styleSheet := anObject
]

{ #category : 'accessing' }
WbPage >> url [

	^ url
]

{ #category : 'accessing' }
WbPage >> url: anObject [

	url := anObject
]
