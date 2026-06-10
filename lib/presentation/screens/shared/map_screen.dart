import 'package:flutter/material.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  int? selectedLocationId;
  
  // --- ADDED: Page Controller to handle swiping between floors ---
  final PageController _pageController = PageController();
  int _currentPage = 0;

  // Added 'page' to your data (0 = Outside, 1 = Floor 1, 2 = Floor 2)
  final List<Map<String, dynamic>> locations = [
    {'id': 1, 'name': 'Main Library', 'type': 'Library', 'x': 30.0, 'y': 40.0, 'page': 0, 'description': 'Open 24/7, Study rooms available'},
    {'id': 2, 'name': 'Building A', 'type': 'Academic', 'x': 60.0, 'y': 30.0, 'page': 1, 'description': 'Computer Science Department'},
    {'id': 3, 'name': 'Building B', 'type': 'Academic', 'x': 40.0, 'y': 60.0, 'page': 2, 'description': 'Engineering Department'},
    {'id': 4, 'name': 'Cafeteria', 'type': 'Food', 'x': 70.0, 'y': 70.0, 'page': 0, 'description': 'Open 7 AM - 8 PM'},
    {'id': 5, 'name': 'Sports Complex', 'type': 'Sports', 'x': 20.0, 'y': 80.0, 'page': 0, 'description': 'Gym, Pool, Tennis Courts'},
    {'id': 6, 'name': 'Administration', 'type': 'Office', 'x': 50.0, 'y': 20.0, 'page': 1, 'description': 'Student Services'}
  ];

  // Demo placeholder images
  final List<String> mapImages = [
    'https://images.unsplash.com/photo-1524661135-423995f22d0b?w=800&q=80', // Outside
    'https://images.unsplash.com/photo-1585955612349-f5385d85fb66?w=800&q=80', // Floor 1
    'https://images.unsplash.com/photo-1503387762-592deb58ef4e?w=800&q=80', // Floor 2
  ];

  final List<String> pageTitles = ['Campus Exterior', 'Building - Floor 1', 'Building - Floor 2'];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  // --- ADDED: Auto-swipe to the correct floor when clicking Quick Access ---
  void _selectLocation(Map<String, dynamic> loc) {
    setState(() {
      selectedLocationId = loc['id'];
      _currentPage = loc['page'];
    });
    // Animate the map to the correct floor
    _pageController.animateToPage(
      loc['page'],
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedLocation = selectedLocationId != null 
        ? locations.firstWhere((loc) => loc['id'] == selectedLocationId)
        : null;

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: Column(
        children: [
          // Header Section
          Container(
            padding: const EdgeInsets.only(top: 60, left: 16, right: 24, bottom: 24),
            decoration: const BoxDecoration(
              color: Colors.blue,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
            ),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Campus Map',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ],
            ),
          ),

          // Main Content Area
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Search Bar
                  TextField(
                    decoration: InputDecoration(
                      hintText: 'Search locations...',
                      prefixIcon: const Icon(Icons.search, color: Colors.grey),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                      contentPadding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Map Tabs (Outside / Floor 1 / Floor 2)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(3, (index) {
                      return GestureDetector(
                        onTap: () => _pageController.animateToPage(index, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut),
                        child: Text(
                          pageTitles[index].split(' ').last, // Just shows Exterior, 1, 2
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: _currentPage == index ? Colors.blue : Colors.grey,
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 12),

                  // --- UPDATED: 3-Page Interactive Map Area ---
                  Container(
                    height: 350,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.blue.shade100, width: 2),
                    ),
                    clipBehavior: Clip.hardEdge, // Keeps the images inside the rounded corners
                    child: PageView.builder(
                      controller: _pageController,
                      onPageChanged: (index) => setState(() => _currentPage = index),
                      itemCount: 3,
                      itemBuilder: (context, pageIndex) {
                        // Filter pins to only show ones that belong on this specific page
                        final pageLocations = locations.where((loc) => loc['page'] == pageIndex).toList();

                        return InteractiveViewer(
                          minScale: 0.8,
                          maxScale: 3.0, // Allows pinch-to-zoom
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              return Stack(
                                children: [
                                  // The Custom Map Image
                                  SizedBox(
                                    width: constraints.maxWidth,
                                    height: constraints.maxHeight,
                                    child: Image.network(
                                      mapImages[pageIndex],
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  
                                  // The Pins for this specific floor
                                  ...pageLocations.map((loc) {
                                    bool isSelected = selectedLocationId == loc['id'];
                                    
                                    double leftPos = (constraints.maxWidth * (loc['x'] / 100)) - 20;
                                    double topPos = (constraints.maxHeight * (loc['y'] / 100)) - 20;

                                    return Positioned(
                                      left: leftPos,
                                      top: topPos,
                                      child: GestureDetector(
                                        onTap: () => setState(() => selectedLocationId = loc['id']),
                                        child: AnimatedContainer(
                                          duration: const Duration(milliseconds: 300),
                                          width: isSelected ? 48 : 40,
                                          height: isSelected ? 48 : 40,
                                          decoration: BoxDecoration(
                                            color: isSelected ? Colors.blue : Colors.white,
                                            shape: BoxShape.circle,
                                            border: Border.all(color: Colors.blue, width: 2),
                                            boxShadow: [
                                              if (isSelected)
                                                BoxShadow(color: Colors.blue.withOpacity(0.4), blurRadius: 12, spreadRadius: 4)
                                            ],
                                          ),
                                          child: Icon(
                                            Icons.location_on,
                                            color: isSelected ? Colors.white : Colors.blue,
                                            size: isSelected ? 24 : 20,
                                          ),
                                        ),
                                      ),
                                    );
                                  }),
                                ],
                              );
                            },
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Selected Location Details Card (Unchanged)
                  if (selectedLocation != null) ...[
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(selectedLocation['name'], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                  Text(selectedLocation['type'], style: TextStyle(color: Colors.grey.shade600, fontSize: 14)),
                                ],
                              ),
                              Container(
                                decoration: const BoxDecoration(color: Colors.blue, shape: BoxShape.circle),
                                child: IconButton(icon: const Icon(Icons.navigation, color: Colors.white), onPressed: () {}),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(selectedLocation['description'], style: TextStyle(color: Colors.grey.shade600)),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: () {},
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.blue, foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                  child: const Text('Get Directions'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () {},
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                  child: const Text('Share'),
                                ),
                              ),
                            ],
                          )
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],

                  // Quick Access List
                  const Text('Quick Access', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  ...locations.map((loc) => _buildQuickAccessCard(loc)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAccessCard(Map<String, dynamic> loc) {
    return GestureDetector(
      onTap: () => _selectLocation(loc), // <-- UPDATED: Now uses the auto-swipe method
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selectedLocationId == loc['id'] ? Colors.blue : Colors.transparent,
            width: 2,
          ),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Row(
          children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(12)),
              child: Icon(Icons.map_outlined, color: Colors.orange.shade500),
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(loc['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                Text('${loc['type']} • Floor ${loc['page']}', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)), // Shows which floor it is on!
              ],
            ),
          ],
        ),
      ),
    );
  }
}