"
I place shapes side by side without overlap, so that they take little space. The shapes keep their size: only their position changes.

I place the shapes one at a time, from the largest to the smallest, each where it costs least. What a place costs depends on the goal:
- by default, how far the angle of the drawing's bounding box is from `#preferredAngle:` (45 degrees, a square). Use it to get a drawing of a given shape, such as `(2 @ 1) angle` for a drawing twice as wide as it is high;
- after `#fitExtent:`, how much a zoom-to-fit in a view of that extent shrinks the drawing. Use it to fill a view, such as the canvas the shapes are shown in. Unlike an angle taken from the view extent, it does not pile the small shapes along a shape wider or higher than the view, leaving the rest of the view empty.

`#gap:` sets the space between two shapes as a ratio of the average shape size: 0.2, the default, is 20 percent.

Packing a drawing of a given shape:
```
| random shapes canvas |
random := Random seed: 42.
shapes := RSGroup new.
50 timesRepeat: [ shapes add: (RSBox new width: (random nextInteger: 40); height: (random nextInteger: 40)) ].
canvas := RSCanvas new.
canvas addAll: shapes.
RSRectanglePackLayout new
	preferredAngle: (2 @ 1) angle;
	on: shapes.
canvas @ RSCanvasController.
canvas open
```

Packing a drawing that fills an 800 by 400 view: replace `preferredAngle: (2 @ 1) angle` by `fitExtent: 800 @ 400`.

`RSHierarchyPackerInteraction` uses me to fill the canvas again each time it is resized.

Instance variables:
- bounds: the bottom right corner of the shapes placed so far.
- fitExtent: the extent of the view to fill, or nil to aim at preferredAngle.
- freeSpace: the rectangles still free to place a shape in.
- gap: the space between two shapes, as a ratio of the average shape size.
- padding: the margin kept around each shape, in pixels: half the gap.
- preferredAngle: the angle, in radians, the bounding box of the drawing should have when fitExtent is nil.
- shouldUseProgressBar: whether placing the shapes shows a progress bar.
"
Class {
	#name : 'RSRectanglePackLayout',
	#superclass : 'RSLayout',
	#instVars : [
		'freeSpace',
		'gap',
		'padding',
		'bounds',
		'preferredAngle',
		'shouldUseProgressBar',
		'fitExtent'
	],
	#category : 'Roassal-Layouts-Core',
	#package : 'Roassal-Layouts',
	#tag : 'Core'
}

{ #category : 'space-calculation' }
RSRectanglePackLayout >> angleCostOf: aCorner [
	"Answer how far the angle of the drawing whose bottom right corner is aCorner is from preferredAngle, relative to preferredAngle."

	| preferredAngleInDegrees |
	preferredAngleInDegrees := preferredAngle radiansToDegrees.
	^ (aCorner degrees - preferredAngleInDegrees) abs / preferredAngleInDegrees + 1
]

{ #category : 'space-calculation' }
RSRectanglePackLayout >> bestSpaceFor: anElement [
	| elementsPadedBox suitableSpaces |

	elementsPadedBox := anElement encompassingRectangle extendBy: padding * 2.

	suitableSpaces := freeSpace select: [ :space |
		elementsPadedBox width <= space width and:
			[ elementsPadedBox height <= space height ] ].

	^ suitableSpaces
		fold: [ :best :current |
			| bestExt currentExt |
			((currentExt := self extentByInserting: elementsPadedBox into: current) <
			(bestExt := self extentByInserting: elementsPadedBox into: best) or: [
				currentExt = bestExt and: [
					current halfPerimeter < best halfPerimeter ] ])
						ifTrue: [ current ]
						ifFalse: [ best ] ]
]

{ #category : 'accessing' }
RSRectanglePackLayout >> boundingBox [
	^ bounds
]

{ #category : 'hook' }
RSRectanglePackLayout >> doExecute: shapes [
	| sortedShapes maxSpace |
	bounds := 0@0.

	maxSpace := shapes
		inject: 0@0
		into: [ :sum :el | sum + el extent ].

	padding := maxSpace / shapes size * gap / 2.
	maxSpace :=(1 + gap) * maxSpace.

	freeSpace := Set with: (0@0 corner: maxSpace).

	sortedShapes := SortedCollection sortBlock:  [ :larger :smaller |
		larger  encompassingRectangle halfPerimeter >
		smaller encompassingRectangle halfPerimeter ].
	sortedShapes addAll: shapes.

	sortedShapes size <= 2 ifTrue: [
		^ RSHorizontalLineLayout on: sortedShapes ].

	self shouldUseProgressBar
		ifTrue: [
			sortedShapes
				do: [ :element | self packIn: element ]
				displayingProgress: 'Laying out elements' ]
		ifFalse: [
			sortedShapes
				do: [ :element | self packIn: element ] ]
]

{ #category : 'public - configuration' }
RSRectanglePackLayout >> doNotUseProgressBar [
	shouldUseProgressBar := false
]

{ #category : 'space-calculation' }
RSRectanglePackLayout >> extentByInserting: aRectangle into: aSpace [
	"Answer the cost of putting aRectangle at the origin of aSpace. The lower the better."

	| futureCorner |
	futureCorner := aSpace origin + aRectangle extent max: bounds.
	^ fitExtent ifNil: [ self angleCostOf: futureCorner ] ifNotNil: [ self fitCostOf: futureCorner ]
]

{ #category : 'space-calculation' }
RSRectanglePackLayout >> fitCostOf: aCorner [
	"Answer how much a zoom-to-fit in a view of fitExtent shrinks the drawing whose bottom right corner is aCorner: the ratio of its side that fills the view.
	To break the ties, it adds a thousandth of the ratio of the other side: of two places that need the same zoom, the one that keeps the drawing smaller wins, so the shapes stay grouped instead of spreading over the free space."

	| widthRatio heightRatio |
	widthRatio := aCorner x / fitExtent x.
	heightRatio := aCorner y / fitExtent y.
	^ (widthRatio max: heightRatio) + ((widthRatio min: heightRatio) / 1000)
]

{ #category : 'accessing' }
RSRectanglePackLayout >> fitExtent [
	"Answer the extent of the view the shapes should fill, or nil to aim at preferredAngle instead. See #fitExtent:."

	^ fitExtent
]

{ #category : 'public - configuration' }
RSRectanglePackLayout >> fitExtent: aPoint [
	"Pack the shapes to fill a view of extent aPoint, such as the extent of the canvas they are shown in: each shape goes where a zoom-to-fit in that view will shrink the drawing the least. When set, preferredAngle is ignored."

	fitExtent := aPoint
]

{ #category : 'accessing' }
RSRectanglePackLayout >> gap [
	"Answer the gap between elements, defined as ''percentage'' of average size. For example, 0.2 means 20%."
	^ gap
]

{ #category : 'accessing' }
RSRectanglePackLayout >> gap: aFloat [
	gap := aFloat
]

{ #category : 'initialization' }
RSRectanglePackLayout >> initialize [
	super initialize.
	self doNotUseProgressBar.
	gap := 0.2.
	preferredAngle := Float pi / 4. "Squared"
]

{ #category : 'execution' }
RSRectanglePackLayout >> packIn: anElement [
	translator translateTopLeftOf: anElement to: (self bestSpaceFor: anElement) origin + padding.
	bounds := bounds max: anElement encompassingRectangle bottomRight + padding.

	self recalculateFreeSpacesWith: anElement
]

{ #category : 'accessing' }
RSRectanglePackLayout >> preferredAngle [
	"Answer the angle (in radians) that the pack algorithm will use to distribute (layout) the elements. For example, setting value of '(2@1) angle', the elements will tend to be distributed horizontally."
	^ preferredAngle
]

{ #category : 'accessing' }
RSRectanglePackLayout >> preferredAngle: angleInRadians [
	preferredAngle := angleInRadians
]

{ #category : 'space-calculation' }
RSRectanglePackLayout >> recalculateFreeSpacesWith: anElement [
	| rectangle |
	rectangle := anElement encompassingRectangle expandBy: padding.
	freeSpace := freeSpace inject: Set new into: [ :set :space |
		 set
			addAll: (space areasOverlapingOutside: rectangle);
			yourself ].

	"remove subspaces"
	freeSpace := freeSpace reject: [ :subspace |
		freeSpace anySatisfy: [ :space |
			space ~~ subspace and: [
				space containsRect: subspace ] ] ]
]

{ #category : 'testing' }
RSRectanglePackLayout >> shouldUseProgressBar [
	^ shouldUseProgressBar
]

{ #category : 'public - configuration' }
RSRectanglePackLayout >> useProgressBar [
	"Public method. Make the layout use a progress bar"
	shouldUseProgressBar := true
]
