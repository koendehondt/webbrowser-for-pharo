# WbBrowser

WbBrowser is an experimental web browser rendering engine for Pharo, built on Bloc
and Toplo. It parses HTML and CSS and renders pages as Bloc elements.

Claude AI implemented it.

## Load with
```smalltalk
Metacello new
    baseline: 'WbBrowser';
    repository: 'github://koendehondt/webbrowser-for-pharo:master/src';
    load
```

## Examples
```smalltalk
WbBrowser openOn: 'https://esug.org'.
WbBrowser openOn: 'https://pharo.org'.
```
