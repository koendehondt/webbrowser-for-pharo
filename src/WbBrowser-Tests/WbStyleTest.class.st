Class {
	#name : 'WbStyleTest',
	#superclass : 'TestCase',
	#category : 'WbBrowser-Tests',
	#package : 'WbBrowser-Tests'
}

{ #category : 'running' }
WbStyleTest >> styleOf: aString [
	"Answer the style of the innermost first element of the given source."

	| element style |
	element := (WbHtmlParser parse: aString) children first.
	style := WbStyle new childStyleFor: element.
	[ element children notEmpty and: [ element children first isElement ] ] whileTrue: [
		element := element children first.
		style := style childStyleFor: element ].
	^ style
]

{ #category : 'tests' }
WbStyleTest >> testBoxPropertiesAreNotInherited [

	| style |
	style := self styleOf: '<blockquote style="background: #ff0000"><div>x'.
	self assert: style marginLeft equals: 0.
	self assert: style background isNil
]

{ #category : 'tests' }
WbStyleTest >> testColors [

	self assert: (WbStyle colorFrom: '#f00') equals: Color red.
	self assert: (WbStyle colorFrom: 'rgb(0, 0, 255)') equals: Color blue.
	self assert: ((WbStyle colorFrom: 'rgba(0, 0, 255, 0.5)') alpha closeTo: 0.5 precision: 0.01).
	self assert: (WbStyle colorFrom: ' Red ') equals: Color red.
	self assert: (WbStyle colorFrom: 'transparent') isNil.
	self assert: (WbStyle colorFrom: 'no-such-color') isNil.
	self assert: (WbStyle colorFrom: '#xyz') isNil
]

{ #category : 'tests' }
WbStyleTest >> testDisplay [

	self assert: (self styleOf: '<div>') display equals: #block.
	self assert: (self styleOf: '<span>') display equals: #inline.
	self assert: (self styleOf: '<li>') display equals: #listItem.
	self assert: (self styleOf: '<script>') isHidden.
	self assert: (self styleOf: '<div hidden>') isHidden.
	self assert: (self styleOf: '<div style="display: none">') isHidden.
	self deny: (self styleOf: '<div>') isHidden
]

{ #category : 'tests' }
WbStyleTest >> testHeadings [

	| style |
	style := self styleOf: '<h1>x'.
	self assert: style fontSize equals: 32.
	self assert: style bold.
	self assert: (self styleOf: '<h3>x') fontSize < style fontSize
]

{ #category : 'tests' }
WbStyleTest >> testInlineStyle [

	| style |
	style := self styleOf: '<span style="color: #00ff00; font-weight: 700; FONT-STYLE: italic; font-size: 20px; text-decoration: line-through; unknown: 1">'.
	self assert: style color equals: (Color r: 0 g: 1 b: 0).
	self assert: style bold.
	self assert: style italic.
	self assert: style strike.
	self assert: style fontSize equals: 20
]

{ #category : 'tests' }
WbStyleTest >> testLinks [

	| style |
	style := self styleOf: '<a href="x.html"><b>x'.
	self assert: style href equals: 'x.html'.
	self assert: style underline.
	self assert: style color equals: WbStyle linkColor.
	self assert: (self styleOf: '<a name="anchor">x') href isNil
]

{ #category : 'tests' }
WbStyleTest >> testRelativeFontSize [

	self assert: (self styleOf: '<div style="font-size: 20px"><span style="font-size: 2em">') fontSize equals: 40.
	self assert: (self styleOf: '<div style="font-size: 20px"><span style="font-size: 50%">') fontSize equals: 10
]

{ #category : 'tests' }
WbStyleTest >> testTextPropertiesAreInherited [

	| style |
	style := self styleOf: '<b><i><span>x'.
	self assert: style bold.
	self assert: style italic.
	self deny: style underline
]
