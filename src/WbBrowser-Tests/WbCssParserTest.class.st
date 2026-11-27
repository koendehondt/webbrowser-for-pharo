Class {
	#name : 'WbCssParserTest',
	#superclass : 'TestCase',
	#category : 'WbBrowser-Tests',
	#package : 'WbBrowser-Tests'
}

{ #category : 'running' }
WbCssParserTest >> rulesIn: aString [
	"Answer the rules that apply to a div element, which is what the tests use as selector."

	^ (WbCssParser parse: aString) rulesFor: (WbHtmlParser parse: '<div>') children first
]

{ #category : 'tests' }
WbCssParserTest >> testBlockAtRulesAreSkipped [

	self assert: (self rulesIn: '@font-face { font-family: x } @keyframes k { from { top: 0 } to { top: 1px } } div { color: red }') size equals: 1
]

{ #category : 'tests' }
WbCssParserTest >> testBracesInsideStrings [

	| rules |
	rules := self rulesIn: 'div::before { content: "}" } div { color: red }'.
	self assert: rules size equals: 1.
	self assert: rules first declarations first value equals: 'red'
]

{ #category : 'tests' }
WbCssParserTest >> testComments [

	self assert: (self rulesIn: '/* div { color: red } */ div /* x */ { color: /* y */ blue }') size equals: 1
]

{ #category : 'tests' }
WbCssParserTest >> testDeclarations [

	| declarations |
	declarations := WbCssParser declarationsFrom: 'Color: Red; margin : 0 auto !important;; --Main: #FFF; bogus'.
	self assert: (declarations collect: [ :each | each property ]) equals: #( 'color' 'margin' '--Main' ).
	self assert: (declarations collect: [ :each | each value ]) equals: #( 'Red' '0 auto' '#FFF' ).
	self assert: (declarations collect: [ :each | each important ]) equals: #( false true false ).
	self assert: declarations third isVariable.
	self deny: declarations first isVariable
]

{ #category : 'tests' }
WbCssParserTest >> testMediaRules [

	self assert: (self rulesIn: '@media screen { div { color: red } }') size equals: 1.
	self assert: (self rulesIn: '@media print { div { color: red } }') isEmpty.
	self assert: (self rulesIn: '@media print, screen and (min-width: 600px) { div { color: red } }') size equals: 1.
	self assert: (self rulesIn: '@media (max-width: 600px) { div { color: red } }') isEmpty.
	self assert: (self rulesIn: '@media not print { div { color: red } }') size equals: 1.
	self assert: (self rulesIn: '@media (prefers-color-scheme: dark) { div { color: red } }') isEmpty
]

{ #category : 'tests' }
WbCssParserTest >> testMediaRulesDependOnTheViewportWidth [

	| sheet |
	sheet := WbCssParser new
		viewportWidth: 500;
		parse: '@media (max-width: 600px) { div { color: red } } @media (min-width: 40em) { p { color: red } }'.
	self assert: sheet ruleCount equals: 1
]

{ #category : 'tests' }
WbCssParserTest >> testNestedRulesAreIgnored [

	| rules |
	rules := self rulesIn: 'div { color: red; & span { color: blue } margin: 0 }'.
	self assert: rules size equals: 1.
	self assert: rules first declarations first property equals: 'color'
]

{ #category : 'tests' }
WbCssParserTest >> testRuleWithInvalidSelectorIsDropped [

	self assert: (self rulesIn: 'div, %% { color: red } div { color: blue }') size equals: 1
]

{ #category : 'tests' }
WbCssParserTest >> testRules [

	| sheet rules |
	sheet := WbCssParser parse: 'div { color: red } p, div { color: blue; margin: 0 } span { color: green }'.
	self assert: sheet ruleCount equals: 3.
	rules := self rulesIn: 'div { color: red } p, div { color: blue; margin: 0 } span { color: green }'.
	self assert: rules size equals: 2.
	self assert: rules second selectors size equals: 2.
	self assert: rules second declarations size equals: 2
]

{ #category : 'tests' }
WbCssParserTest >> testSemicolonsInsideParenthesesAndStrings [

	| declarations |
	declarations := WbCssParser declarationsFrom: 'background: url(data:image/png;base64,AAAA) red; content: "a;b"; color: blue'.
	self assert: declarations size equals: 3.
	self assert: declarations first value equals: 'url(data:image/png;base64,AAAA) red'.
	self assert: declarations last property equals: 'color'
]

{ #category : 'tests' }
WbCssParserTest >> testSeveralSourcesInOneSheet [

	| sheet parser |
	sheet := WbStyleSheet new.
	parser := WbCssParser new.
	parser parse: 'div { color: red }' into: sheet.
	parser parse: 'div { color: blue }' into: sheet.
	self assert: sheet ruleCount equals: 2.
	self assert: ((sheet rulesFor: (WbHtmlParser parse: '<div>') children first) collect: [ :each | each order ]) asArray equals: #( 1 2 )
]

{ #category : 'tests' }
WbCssParserTest >> testStatementAtRulesAreSkipped [

	self assert: (self rulesIn: '@charset "utf-8"; @import url("a.css;b"); div { color: red }') size equals: 1
]

{ #category : 'tests' }
WbCssParserTest >> testSupportsRulesAreKept [

	self assert: (self rulesIn: '@supports (display: grid) { @media screen { div { color: red } } }') size equals: 1
]
