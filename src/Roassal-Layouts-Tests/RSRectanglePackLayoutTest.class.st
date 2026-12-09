"
I test `RSRectanglePackLayout` on a shape 100 wide and 10 high, followed by ten squares of 10.

Packed to a square angle, the squares pile under the wide shape until the drawing is as high as it is wide. Packed to fill a square view, they stay in rows under it, since a higher drawing would not be shown bigger.
"
Class {
	#name : 'RSRectanglePackLayoutTest',
	#superclass : 'RSLayoutTestCase',
	#instVars : [
		'shapes'
	],
	#category : 'Roassal-Layouts-Tests',
	#package : 'Roassal-Layouts-Tests'
}

{ #category : 'utilities' }
RSRectanglePackLayoutTest >> assertNoOverlap [

	shapes withIndexDo: [ :shape :index | (shapes allButFirst: index) do: [ :other | self deny: (shape encompassingRectangle intersects: other encompassingRectangle) ] ]
]

{ #category : 'utilities' }
RSRectanglePackLayoutTest >> boundingBox [

	^ shapes allButFirst inject: shapes first encompassingRectangle into: [ :rectangle :shape | rectangle merge: shape encompassingRectangle ]
]

{ #category : 'running' }
RSRectanglePackLayoutTest >> setUp [

	super setUp.
	shapes := OrderedCollection with: (RSLayoutNode new
		           extent: 100 @ 10;
		           yourself).
	10 timesRepeat: [
		shapes add: (RSLayoutNode new
			 extent: 10 @ 10;
			 yourself) ]
]

{ #category : 'tests' }
RSRectanglePackLayoutTest >> testFitExtent [

	RSRectanglePackLayout new
		fitExtent: 100 @ 100;
		on: shapes.

	self assertNoOverlap.
	self assert: self boundingBox width equals: 100.
	self assert: self boundingBox height < 50
]

{ #category : 'tests' }
RSRectanglePackLayoutTest >> testFitExtentIgnoresPreferredAngle [

	RSRectanglePackLayout new
		preferredAngle: (1 @ 2) angle;
		fitExtent: 100 @ 100;
		on: shapes.

	self assert: self boundingBox height < 50
]

{ #category : 'tests' }
RSRectanglePackLayoutTest >> testPreferredAngle [

	RSRectanglePackLayout new
		preferredAngle: (100 @ 100) angle;
		on: shapes.

	self assertNoOverlap.
	self assert: self boundingBox width equals: 100.
	self assert: self boundingBox height > 90
]
