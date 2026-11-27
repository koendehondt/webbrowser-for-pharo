"
I am the root of a document tree.
"
Class {
	#name : 'WbDocument',
	#superclass : 'WbElement',
	#category : 'WbBrowser-DOM',
	#package : 'WbBrowser',
	#tag : 'DOM'
}

{ #category : 'initialization' }
WbDocument >> initialize [

	super initialize.
	tag := '#document'
]

{ #category : 'testing' }
WbDocument >> isDocument [

	^ true
]

{ #category : 'accessing' }
WbDocument >> title [
	"Answer the contents of my title element, or nil."

	^ (self firstElementNamed: 'title') ifNotNil: [ :title | title textContent trimBoth ]
]
