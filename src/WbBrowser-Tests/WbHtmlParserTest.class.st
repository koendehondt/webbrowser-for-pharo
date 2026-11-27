Class {
	#name : 'WbHtmlParserTest',
	#superclass : 'TestCase',
	#category : 'WbBrowser-Tests',
	#package : 'WbBrowser-Tests'
}

{ #category : 'running' }
WbHtmlParserTest >> parse: aString [

	^ WbHtmlParser parse: aString
]

{ #category : 'tests' }
WbHtmlParserTest >> testAttributes [

	| element |
	element := (self parse: '<A HREF="a.html" class=x data-y=''1 2'' hidden>link</A>') children first.
	self assert: element tag equals: 'a'.
	self assert: (element attributeAt: 'href') equals: 'a.html'.
	self assert: (element attributeAt: 'class') equals: 'x'.
	self assert: (element attributeAt: 'data-y') equals: '1 2'.
	self assert: (element hasAttribute: 'hidden').
	self deny: (element hasAttribute: 'id')
]

{ #category : 'tests' }
WbHtmlParserTest >> testCommentsAndDoctypeAreSkipped [

	| document |
	document := self parse: '<!DOCTYPE html><!-- <p>no</p> --><p>yes</p>'.
	self assert: document children size equals: 1.
	self assert: document textContent equals: 'yes'
]

{ #category : 'tests' }
WbHtmlParserTest >> testEntities [

	self assert: (WbHtmlParser decodeEntities: 'a &lt; b &amp;&amp; c &gt; d') equals: 'a < b && c > d'.
	self assert: (WbHtmlParser decodeEntities: '&#65;&#x42;&#X43;') equals: 'ABC'.
	self assert: (WbHtmlParser decodeEntities: 'caf&eacute;') equals: 'caf' , (Character value: 233) asString.
	self assert: (WbHtmlParser decodeEntities: '&mdash;') first codePoint equals: 8212
]

{ #category : 'tests' }
WbHtmlParserTest >> testImpliedEndTags [

	| document |
	document := self parse: '<p>one<p>two<ul><li>a<li>b</ul><table><tr><td>1<td>2<tr><td>3</table>'.
	self assert: (document children collect: [ :each | each tag ]) asArray equals: #( 'p' 'p' 'ul' 'table' ).
	self assert: ((document elementsNamed: 'li') collect: [ :each | each textContent ]) asArray equals: #( 'a' 'b' ).
	self assert: (document elementsNamed: 'tr') size equals: 2.
	self assert: (document elementsNamed: 'tr') first children size equals: 2
]

{ #category : 'tests' }
WbHtmlParserTest >> testLoneLessThanIsText [

	self assert: (self parse: '1 < 2 and 3 <') textContent equals: '1 < 2 and 3 <'
]

{ #category : 'tests' }
WbHtmlParserTest >> testNestedElements [

	| document paragraph |
	document := self parse: '<p>Hello <b>big</b> world</p>'.
	paragraph := document children first.
	self assert: paragraph tag equals: 'p'.
	self assert: paragraph children size equals: 3.
	self assert: paragraph children second tag equals: 'b'.
	self assert: paragraph textContent equals: 'Hello big world'
]

{ #category : 'tests' }
WbHtmlParserTest >> testRawTextElements [

	| document |
	document := self parse: '<script>if (a < b && c) { x = "</p>" }</SCRIPT><p>after'.
	self assert: (document firstElementNamed: 'script') textContent equals: 'if (a < b && c) { x = "</p>" }'.
	self assert: (document firstElementNamed: 'p') textContent equals: 'after'
]

{ #category : 'tests' }
WbHtmlParserTest >> testStrayEndTagIsIgnored [

	| document |
	document := self parse: '<div>a</span>b</div>c'.
	self assert: document children first textContent equals: 'ab'.
	self assert: document children size equals: 2
]

{ #category : 'tests' }
WbHtmlParserTest >> testTitle [

	self assert: (self parse: '<html><head><title> Tom &amp; Jerry </title></head>') title equals: 'Tom & Jerry'.
	self assert: (self parse: '<p>none') title isNil
]

{ #category : 'tests' }
WbHtmlParserTest >> testUnclosedElementsAreClosedAtTheEnd [

	| document |
	document := self parse: '<div><b>bold'.
	self assert: (document firstElementNamed: 'b') parent tag equals: 'div'.
	self assert: document textContent equals: 'bold'
]

{ #category : 'tests' }
WbHtmlParserTest >> testUnknownEntitiesAreKept [

	self assert: (WbHtmlParser decodeEntities: 'a & b &unknown; &#; c&') equals: 'a & b &unknown; &#; c&'
]

{ #category : 'tests' }
WbHtmlParserTest >> testVoidElementsHaveNoChildren [

	| document |
	document := self parse: '<p>one<br>two<img src=a.png>three</p>'.
	self assert: (document firstElementNamed: 'br') children isEmpty.
	self assert: (document firstElementNamed: 'img') parent tag equals: 'p'.
	self assert: document children first children size equals: 5
]
