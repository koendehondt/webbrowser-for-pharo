"
I am the baseline for WbBrowser, a web browser rendering engine built on Bloc and Toplo.

Load with:

	Metacello new
		baseline: 'WbBrowser';
		repository: 'github://koendehondt/webbrowser-for-pharo:master/src';
		load
"
Class {
	#name : 'BaselineOfWbBrowser',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfWbBrowser',
	#package : 'BaselineOfWbBrowser'
}

{ #category : 'baselines' }
BaselineOfWbBrowser >> baseline: spec [

	<baseline>

	spec for: #common do: [
		spec
			baseline: 'Toplo'
			with: [ spec repository: 'github://pharo-graphics/Toplo:v0.10.0/src' ].
		spec
			package: 'WbBrowser' with: [ spec requires: #( 'Toplo' ) ];
			package: 'WbBrowser-Tests' with: [ spec requires: #( 'WbBrowser' ) ].
		spec
			group: 'Core' with: #( 'WbBrowser' );
			group: 'Tests' with: #( 'WbBrowser-Tests' );
			group: 'default' with: #( 'Core' 'Tests' ) ]
]
