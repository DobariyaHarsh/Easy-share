# LAB 4 – Designing UI Screens Using Layouts, Widgets & Components

**Subject:** Mobile Application Development  
**Project Name:** EasyShare – Wireless File Sharing Application  
**Platform:** Flutter (Android)

---

## AIM

To design and build user interface screens for a wireless file sharing mobile application using Flutter layouts, widgets, and components, and to create clean, responsive, and user-friendly UI screens.

---

## INTRODUCTION

User Interface (UI) design is a critical aspect of mobile application development. A well-designed UI enhances user experience, ensures ease of navigation, and improves overall application usability. Flutter, Google's open-source UI toolkit, provides a rich set of widgets and layout mechanisms that enable developers to create beautiful, natively compiled applications for mobile platforms.

In this practical, we focus on designing UI screens for **EasyShare**, a wireless file sharing application that enables users to send and receive files seamlessly between devices. The application requires intuitive interfaces that allow users to quickly access file sharing functionalities.

Flutter follows a widget-based architecture where everything is a widget – from structural elements like rows and columns to stylistic elements like padding and themes. This approach provides flexibility and consistency in building complex user interfaces.

---

## PRACTICAL OBJECTIVES

By the end of this practical, students will be able to:

1. Understand and implement Flutter layout widgets (Container, Row, Column, Stack)
2. Design a functional Login Screen with proper input validation UI
3. Design a Home/Dashboard Screen with action cards for file sharing operations
4. Apply styling techniques including padding, margins, and rounded corners
5. Implement responsive UI design principles using Expanded, Flexible, and MediaQuery
6. Create reusable custom widgets for buttons, text fields, and feature cards
7. Apply Material Design principles for consistent visual appearance
8. Understand the widget tree structure in Flutter applications

---

## WHAT TO DO / HOW TO DO

### Step 1: Understanding Flutter Layout System

Flutter uses a composition-based approach where complex UIs are built by combining simpler widgets. The key layout concepts are:

**a) Container Widget**
- Acts as a box model widget
- Provides properties for decoration, padding, margin, width, height, and alignment
- Used to wrap other widgets and apply styling

**b) Row and Column Widgets**
- Row: Arranges children horizontally (main axis: horizontal)
- Column: Arranges children vertically (main axis: vertical)
- Use `mainAxisAlignment` for positioning along the main axis
- Use `crossAxisAlignment` for positioning along the cross axis

**c) Stack Widget**
- Allows widgets to overlap each other
- Useful for placing elements on top of images or creating layered effects
- Children are positioned using `Positioned` widget

**d) Padding and SizedBox**
- Padding: Adds space around a widget's content
- SizedBox: Creates fixed-size boxes or gaps between widgets

---

### Step 2: Designing the Login Screen

The Login Screen serves as the entry point for users and must be visually appealing while maintaining functionality.

**Screen Layout Structure:**

```
SafeArea
└── SingleChildScrollView
    └── Column (centered)
        ├── SizedBox (top spacing)
        ├── Image (App Logo)
        ├── SizedBox (spacing)
        ├── Text (Welcome Message)
        ├── SizedBox (spacing)
        ├── Container (Email TextField)
        ├── SizedBox (spacing)
        ├── Container (Password TextField with visibility toggle)
        ├── SizedBox (spacing)
        ├── ElevatedButton (Login Button)
        ├── SizedBox (spacing)
        └── TextButton (Create Account Link)
```

**Design Elements for Login Screen:**

| Component | Widget Used | Purpose |
|-----------|-------------|---------|
| App Logo | Image.asset / Container | Brand identity display |
| Email Field | TextField | User email/username input |
| Password Field | TextField with obscureText | Secure password entry |
| Visibility Toggle | IconButton | Show/hide password |
| Login Button | ElevatedButton | Submit credentials |
| Create Account | TextButton | Navigation to registration |

**Styling Approach for Login Screen:**

1. **Logo Placement:** Center-aligned at the top with adequate spacing
2. **Input Fields:** 
   - Use `InputDecoration` for consistent styling
   - Add prefix icons (email icon, lock icon)
   - Apply rounded borders using `OutlineInputBorder`
   - Set `borderRadius` for rounded corners
3. **Login Button:**
   - Full width using `double.infinity`
   - Rounded corners with `RoundedRectangleBorder`
   - Contrasting background color for visibility
4. **Color Theme:** Consistent primary color (e.g., blue or teal shades suitable for file sharing apps)

---

### Step 3: Designing the Home/Dashboard Screen

The Dashboard Screen provides quick access to the core functionalities: sending and receiving files.

**Screen Layout Structure:**

```
Scaffold
├── AppBar (App Title)
└── SafeArea
    └── Padding
        └── Column
            ├── Text (Welcome/Greeting)
            ├── SizedBox (spacing)
            ├── Row / Column (Feature Cards)
            │   ├── Card (Send Files)
            │   └── Card (Receive Files)
            ├── SizedBox (spacing)
            └── Text (Instructions/Status)
```

**Design Elements for Dashboard Screen:**

| Component | Widget Used | Purpose |
|-----------|-------------|---------|
| App Header | AppBar | Title and navigation |
| Send Files Card | Card with InkWell | Initiate file sending |
| Receive Files Card | Card with InkWell | Initiate file receiving |
| Feature Icons | Icon widget | Visual representation |
| Action Labels | Text widget | Describe actions |

**Feature Card Design:**

Each action card should contain:
- Large, recognizable icon (send/download icon)
- Clear action text
- Subtle background color differentiation
- Ripple effect on tap using `InkWell`
- Rounded corners using `borderRadius`
- Elevation for depth effect

---

### Step 4: Implementing Flutter Widgets

**4.1 Text Widget**
- Displays text content
- Style using `TextStyle` with properties: fontSize, fontWeight, color, letterSpacing

**4.2 Icon Widget**
- Displays Material icons
- Properties: icon data, size, color
- Use `Icons` class for built-in icons

**4.3 Image Widget**
- `Image.asset()` for local images
- `Image.network()` for remote images
- Use `fit` property for scaling (BoxFit.contain, BoxFit.cover)

**4.4 TextField Widget**
- Text input component
- `InputDecoration` for styling
- `controller` for managing input value
- `obscureText` for password fields
- `prefixIcon` and `suffixIcon` for icons

**4.5 ElevatedButton Widget**
- Material Design button with elevation
- `onPressed` callback for handling taps
- `style` property for customization using `ElevatedButton.styleFrom()`

**4.6 Card Widget**
- Material Design card with elevation and rounded corners
- `elevation` property for shadow depth
- `shape` property for custom border radius
- Wrap content in `Padding` for internal spacing

---

### Step 5: Applying UI Styling Techniques

**5.1 Padding and Margin**
```
Padding:  Space inside the widget boundary
Margin:   Space outside the widget boundary (use Container's margin property)
```

**Implementation Approach:**
- Use `EdgeInsets.all()` for uniform spacing
- Use `EdgeInsets.symmetric()` for horizontal/vertical spacing
- Use `EdgeInsets.only()` for specific side spacing

**5.2 Rounded Corners**
- For Container: Use `BoxDecoration` with `borderRadius`
- For Card: Use `shape` with `RoundedRectangleBorder`
- For Button: Use `shape` in button style
- For TextField: Use `OutlineInputBorder` with `borderRadius`

**5.3 Consistent Color Theme**
- Define primary color for main actions
- Define secondary color for accents
- Use light background for cards
- Ensure sufficient contrast for text readability

**5.4 Material Design Elements**
- Follow 8dp grid system for spacing
- Use standard elevation values (2, 4, 8)
- Implement ripple effects using `InkWell`
- Use Material icons for consistency

---

### Step 6: Implementing Responsive UI Design

**6.1 Expanded Widget**
- Takes remaining available space along the main axis
- Used inside Row or Column
- Distributes space proportionally using `flex` property

**6.2 Flexible Widget**
- Similar to Expanded but doesn't force child to fill space
- Child can be smaller than allocated space
- Useful for dynamic content sizing

**6.3 MediaQuery**
- Provides screen dimensions and device information
- Access using: `MediaQuery.of(context).size`
- Use for calculating proportional sizes
- Adapt layouts based on screen width/height

**6.4 SafeArea**
- Ensures content avoids system UI (notches, status bar)
- Wraps main content of screens
- Automatically adds necessary padding

**Responsive Design Strategy for EasyShare:**

| Screen Width | Layout Adaptation |
|--------------|-------------------|
| < 360dp | Single column, compact cards |
| 360-600dp | Standard mobile layout |
| > 600dp | Can use Row for side-by-side cards |

---

### Step 7: Creating Reusable UI Components

Creating custom widgets improves code maintainability and ensures UI consistency.

**7.1 Custom Button Widget**

Purpose: Reusable button with consistent styling across the app

Parameters to accept:
- `text` (String): Button label
- `onPressed` (VoidCallback): Tap handler
- `backgroundColor` (Color): Optional custom color
- `isLoading` (bool): Show loading indicator

Features:
- Consistent border radius
- Standard padding and text style
- Loading state handling

**7.2 Custom Text Field Widget**

Purpose: Reusable input field with EasyShare styling

Parameters to accept:
- `hintText` (String): Placeholder text
- `prefixIcon` (IconData): Leading icon
- `obscureText` (bool): For password fields
- `controller` (TextEditingController): Input controller
- `suffixIcon` (Widget): Optional trailing widget

Features:
- Consistent border styling
- Standard padding
- Built-in validation display

**7.3 Reusable Feature Card Widget**

Purpose: Action cards for Send/Receive functionality

Parameters to accept:
- `title` (String): Card title
- `icon` (IconData): Feature icon
- `iconColor` (Color): Icon tint
- `onTap` (VoidCallback): Tap handler
- `backgroundColor` (Color): Card background

Features:
- Consistent card dimensions
- Ripple effect on tap
- Centered icon and text layout
- Rounded corners and elevation

---

### Step 8: Widget Tree for EasyShare Screens

**Login Screen Widget Tree:**

```
MaterialApp
└── Scaffold
    └── Body: SafeArea
        └── SingleChildScrollView
            └── Padding
                └── Column
                    ├── SizedBox (height: 60)
                    ├── Container (Logo)
                    │   └── Image
                    ├── SizedBox (height: 40)
                    ├── Text ("Welcome to EasyShare")
                    ├── SizedBox (height: 30)
                    ├── CustomTextField (Email)
                    ├── SizedBox (height: 16)
                    ├── CustomTextField (Password)
                    ├── SizedBox (height: 24)
                    ├── CustomButton ("Login")
                    ├── SizedBox (height: 16)
                    └── TextButton ("Create Account")
```

**Dashboard Screen Widget Tree:**

```
MaterialApp
└── Scaffold
    ├── AppBar
    │   └── Text ("EasyShare")
    └── Body: SafeArea
        └── Padding
            └── Column
                ├── Text ("Share Files Instantly")
                ├── SizedBox (height: 40)
                ├── Expanded
                │   └── Column
                │       ├── FeatureCard (Send Files)
                │       ├── SizedBox (height: 20)
                │       └── FeatureCard (Receive Files)
                └── Text ("Tap to start sharing")
```

---

## EXPECTED OUTCOME

Upon successful completion of this practical, students will have:

1. **Login Screen** featuring:
   - Centered application logo
   - Email/Username input field with appropriate icon
   - Password field with visibility toggle functionality
   - Styled login button with rounded corners
   - "Create Account" navigation link
   - Responsive layout that works across different screen sizes

2. **Home/Dashboard Screen** featuring:
   - Application header with title
   - Two prominent action cards:
     - **Send Files Card:** With upload/send icon, allowing users to initiate file sending
     - **Receive Files Card:** With download/receive icon, allowing users to receive incoming files
   - Clean, intuitive layout following Material Design guidelines
   - Consistent color scheme throughout

3. **Technical Understanding:**
   - Proficiency in using Flutter layout widgets
   - Ability to create custom reusable components
   - Understanding of responsive design principles
   - Knowledge of Material Design implementation in Flutter

4. **Visual Characteristics:**
   - Professional appearance suitable for a file sharing application
   - Consistent spacing and alignment
   - Readable typography with proper contrast
   - Intuitive iconography representing file sharing actions

---

## SUBMISSION REQUIREMENTS

Students must submit the following:

1. **Lab Record Entry** containing:
   - Handwritten/typed AIM and objectives
   - Brief introduction to Flutter layouts
   - Widget tree diagrams for both screens
   - Explanation of key widgets used
   - Screenshots of designed screens (Login and Dashboard)

2. **Screenshots:**
   - Login Screen (portrait orientation)
   - Dashboard Screen (portrait orientation)
   - Both screens should display actual rendered UI

3. **Diagram:**
   - Widget hierarchy diagram for at least one screen
   - Flow diagram showing user navigation between screens

4. **Written Explanation (1-2 paragraphs each):**
   - How layouts were structured
   - How responsiveness was achieved
   - How custom widgets were implemented

5. **Viva Questions Preparation:**
   - Difference between Row and Column
   - Purpose of SafeArea widget
   - How to make TextField obscure text
   - Difference between Expanded and Flexible
   - How to apply rounded corners to a Container
   - What is MediaQuery used for
   - How to create a reusable widget in Flutter

---

## CONCLUSION

This practical demonstrates the fundamental UI design concepts in Flutter for building a wireless file sharing application. Through the design of Login and Dashboard screens, students gain hands-on experience with Flutter's widget system, layout mechanisms, and styling techniques. The skills acquired in this practical form the foundation for building more complex, production-ready mobile applications.

The EasyShare application interface exemplifies clean, user-centric design principles where functionality meets aesthetics. By creating reusable components, students also learn industry-standard practices for maintainable code architecture.

---

**Date:** _________________

**Signature:** _________________

---

*End of LAB 4 Documentation*
