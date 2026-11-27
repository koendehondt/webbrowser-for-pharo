Class {
	#name : 'WbCssSelectorTest',
	#superclass : 'TestCase',
	#instVars : [
		'document'
	],
	#category : 'WbBrowser-Tests',
	#package : 'WbBrowser-Tests'
}

{ #category : 'running' }
WbCssSelectorTest >> setUp [

	super setUp.
	document := WbHtmlParser parse: '<html><body><div id="main" class="box wide"><p class="intro" lang="en-GB">one <a href="https://pharo.org" class="external">link</a> <a name="x">anchor</a></p><p>two <em>em</em></p><ul><li>a</li><li class="x">b</li><li>c</li><li>d</li></ul></div><p title="A b">three</p></body></html>'
]

{ #category : 'tests' }
WbCssSelectorTest >> testAttributes [

	self assert: (self textOfElementsMatching: 'a[href]') equals: #( 'link' ).
	self assert: (self textOfElementsMatching: '[name=x]') equals: #( 'anchor' ).
	self assert: (self textOfElementsMatching: '[name="x"]') equals: #( 'anchor' ).
	self assert: (self textOfElementsMatching: '[href^="https:"]') equals: #( 'link' ).
	self assert: (self textOfElementsMatching: '[href$=".org"]') equals: #( 'link' ).
	self assert: (self textOfElementsMatching: '[href*="pharo"]') equals: #( 'link' ).
	self assert: (self textOfElementsMatching: '[class~="wide"]') size equals: 1.
	self assert: (self textOfElementsMatching: '[class~="wid"]') isEmpty.
	self assert: (self textOfElementsMatching: '[lang|=en]') size equals: 1.
	self assert: (self textOfElementsMatching: '[title="A b"]') equals: #( 'three' )
]

{ #category : 'tests' }
WbCssSelectorTest >> testCombinators [

	self assert: (self textOfElementsMatching: 'div a') equals: #( 'link' 'anchor' ).
	self assert: (self textOfElementsMatching: 'body > p') equals: #( 'three' ).
	self assert: (self textOfElementsMatching: 'div > a') isEmpty.
	self assert: (self textOfElementsMatching: 'div>p>a.external') equals: #( 'link' ).
	self assert: (self textOfElementsMatching: 'li.x + li') equals: #( 'c' ).
	self assert: (self textOfElementsMatching: 'li.x ~ li') equals: #( 'c' 'd' ).
	self assert: (self textOfElementsMatching: 'p + ul li') size equals: 4.
	self assert: (self textOfElementsMatching: 'html body div p em') equals: #( 'em' ).
	self assert: (self textOfElementsMatching: 'ul em') isEmpty
]

{ #category : 'tests' }
WbCssSelectorTest >> testDynamicPseudoClassesAndPseudoElementsNeverMatch [

	self assert: (self textOfElementsMatching: 'a:hover') isEmpty.
	self assert: (self textOfElementsMatching: 'a:visited') isEmpty.
	self assert: (self textOfElementsMatching: 'li::before') isEmpty.
	self assert: (self textOfElementsMatching: 'li:after') isEmpty.
	self assert: (WbCssSelector fromString: 'a:hover') neverMatches.
	self deny: (WbCssSelector fromString: 'a:link') neverMatches
]

{ #category : 'tests' }
WbCssSelectorTest >> testEscapedIdentifier [

	| element |
	element := (WbHtmlParser parse: '<div class="md:flex">') children first.
	self assert: ((WbCssSelector fromString: '.md\:flex') matches: element)
]

{ #category : 'tests' }
WbCssSelectorTest >> testIdAndClass [

	self assert: (self textOfElementsMatching: '#main') size equals: 1.
	self assert: (self textOfElementsMatching: '.x') equals: #( 'b' ).
	self assert: (self textOfElementsMatching: 'li.x') equals: #( 'b' ).
	self assert: (self textOfElementsMatching: 'div.wide.box#main') size equals: 1.
	self assert: (self textOfElementsMatching: 'p.x') isEmpty.
	self assert: (self textOfElementsMatching: '.X') isEmpty
]

{ #category : 'tests' }
WbCssSelectorTest >> testLogicalPseudoClasses [

	self assert: (self textOfElementsMatching: 'li:not(.x)') equals: #( 'a' 'c' 'd' ).
	self assert: (self textOfElementsMatching: 'li:not(.x, :first-child)') equals: #( 'c' 'd' ).
	self assert: (self textOfElementsMatching: ':is(em, li.x)') equals: #( 'em' 'b' ).
	self assert: (self textOfElementsMatching: 'a:link') equals: #( 'link' )
]

{ #category : 'tests' }
WbCssSelectorTest >> testSpecificity [

	| specificity |
	specificity := [ :source | (WbCssSelector fromString: source) specificity ].
	self assert: (specificity value: '*') equals: 0.
	self assert: (specificity value: 'li') equals: 1.
	self assert: (specificity value: 'ul li') equals: 2.
	self assert: (specificity value: 'li.x') equals: 101.
	self assert: (specificity value: 'a[href]:first-child') equals: 201.
	self assert: (specificity value: '#main li.x') equals: 10101.
	self assert: (specificity value: '#main') > (specificity value: 'ul li.a.b.c.d.e')
]

{ #category : 'tests' }
WbCssSelectorTest >> testStructuralPseudoClasses [

	self assert: (self textOfElementsMatching: 'li:first-child') equals: #( 'a' ).
	self assert: (self textOfElementsMatching: 'li:last-child') equals: #( 'd' ).
	self assert: (self textOfElementsMatching: 'li:nth-child(2)') equals: #( 'b' ).
	self assert: (self textOfElementsMatching: 'li:nth-child(odd)') equals: #( 'a' 'c' ).
	self assert: (self textOfElementsMatching: 'li:nth-child(2n)') equals: #( 'b' 'd' ).
	self assert: (self textOfElementsMatching: 'li:nth-child(n+3)') equals: #( 'c' 'd' ).
	self assert: (self textOfElementsMatching: 'li:nth-child(-n + 2)') equals: #( 'a' 'b' ).
	self assert: (self textOfElementsMatching: 'li:nth-last-child(1)') equals: #( 'd' ).
	self assert: (self textOfElementsMatching: 'em:only-child') equals: #( 'em' ).
	self assert: (self textOfElementsMatching: 'div > p:last-of-type') equals: #( 'two em' ).
	self assert: (self textOfElementsMatching: ':root') size equals: 1
]

{ #category : 'tests' }
WbCssSelectorTest >> testSyntaxErrors [

	#( '' '%' 'div >' '> div' 'div,' 'a[href' 'a[=x]' '.' '#' 'li:nth-child(x)' ) do: [ :each |
		self should: [ WbCssSelector fromString: each ] raise: Error ]
]

{ #category : 'tests' }
WbCssSelectorTest >> testTypeAndUniversal [

	self assert: (self textOfElementsMatching: 'em') equals: #( 'em' ).
	self assert: (self textOfElementsMatching: 'EM') equals: #( 'em' ).
	self assert: (self textOfElementsMatching: 'li') size equals: 4.
	self assert: (self textOfElementsMatching: '*') size equals: 14
]

{ #category : 'running' }
WbCssSelectorTest >> textOfElementsMatching: aString [
	"Answer the text of the elements matched by the selector, in document order."

	| selector result |
	selector := WbCssSelector fromString: aString.
	result := OrderedCollection new.
	document allElementsDo: [ :each | (selector matches: each) ifTrue: [ result add: each textContent ] ].
	^ result asArray
]
