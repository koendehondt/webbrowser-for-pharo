"
I stand in for a WbBrowser in tests of the rendering of images: I hand every image that is asked for the same form, at once.
"
Class {
	#name : 'WbImageBrowserStub',
	#superclass : 'Object',
	#instVars : [
		'form'
	],
	#category : 'WbBrowser-Tests',
	#package : 'WbBrowser-Tests'
}

{ #category : 'instance creation' }
WbImageBrowserStub class >> extent: aPoint [

	^ self new setForm: (Form extent: aPoint depth: 32)
]

{ #category : 'browser' }
WbImageBrowserStub >> loadImage: aUrl do: aBlock [

	aBlock value: form
]

{ #category : 'browser' }
WbImageBrowserStub >> navigateTo: aUrl [
]

{ #category : 'initialization' }
WbImageBrowserStub >> setForm: aForm [

	form := aForm
]

{ #category : 'browser' }
WbImageBrowserStub >> showStatus: aString [
]
