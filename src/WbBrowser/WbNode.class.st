"
I am an abstract node of the document tree built by WbHtmlParser.
"
Class {
	#name : 'WbNode',
	#superclass : 'Object',
	#instVars : [
		'parent'
	],
	#category : 'WbBrowser-DOM',
	#package : 'WbBrowser',
	#tag : 'DOM'
}

{ #category : 'accessing' }
WbNode >> ancestorNamed: aTag [
	"Answer my nearest ancestor with the given tag, or nil."

	| ancestor |
	ancestor := parent.
	[ ancestor isNil or: [ ancestor tag = aTag ] ] whileFalse: [ ancestor := ancestor parent ].
	^ ancestor
]

{ #category : 'testing' }
WbNode >> isDocument [

	^ false
]

{ #category : 'testing' }
WbNode >> isElement [

	^ false
]

{ #category : 'testing' }
WbNode >> isText [

	^ false
]

{ #category : 'accessing' }
WbNode >> parent [

	^ parent
]

{ #category : 'accessing' }
WbNode >> parent: anElement [

	parent := anElement
]

{ #category : 'accessing' }
WbNode >> textContent [

	^ String new
]
