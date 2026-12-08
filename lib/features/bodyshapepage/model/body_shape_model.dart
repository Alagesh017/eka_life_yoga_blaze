class BodyShape {
  final String name;
  final String image;

  BodyShape({required this.name, required this.image});
}

final List<BodyShape> femaleBodyShapes = [
  BodyShape(name: 'Rectangle', image: 'assets/images/rectangle_female.png'),
  BodyShape(name: 'Hourglass', image: 'assets/images/hourglass_female.png'),
  BodyShape(name: 'Pear', image: 'assets/images/pear_female.png'),
  BodyShape(name: 'Apple', image: 'assets/images/apple_female.png'),
];

final List<BodyShape> maleBodyShapes = [
  BodyShape(name: 'Rectangle', image: 'assets/images/rectangle_male.png'),
  BodyShape(name: 'Triangle', image: 'assets/images/triangle_male.png'),
  BodyShape(name: 'Oval', image: 'assets/images/oval_male.png'),
  BodyShape(name: 'Inverted Triangle', image: 'assets/images/inverted_triangle_male.png'),
];
