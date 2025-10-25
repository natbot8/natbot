//
//  ContentView.swift
//  MathApp
//
//  Created by Nate Botwick on 10/24/25.
//

import SwiftUI

// MARK: - Model

struct Node: Identifiable, Hashable {
    let id = UUID()
    var value: Int?
    let row: Int
    let col: Int
    
    var isEmpty: Bool { value == nil }
}

struct Edge: Hashable {
    let from: UUID
    let to: UUID
}

// MARK: - Preference to collect node centers

struct NodeCenterKey: PreferenceKey {
    static var defaultValue: [UUID: Anchor<CGPoint>] = [:]
    static func reduce(value: inout [UUID: Anchor<CGPoint>], nextValue: () -> [UUID: Anchor<CGPoint>]) {
        value.merge(nextValue(), uniquingKeysWith: { $1 })
    }
}

// MARK: - Views

struct NodeView: View {
    let node: Node
    let isSelected: Bool
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            ZStack {
                Circle()
                    .fill(isSelected ? Color.blue.opacity(0.6) : Color.blue.opacity(0.3))
                    .overlay(Circle().stroke(isSelected ? Color.blue : Color.black, lineWidth: isSelected ? 3 : 2))
                    .frame(width: 50, height: 50)
                
                if let value = node.value {
                    Text("\(value)")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.black)
                } else {
                    Text("?")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.gray)
                }
            }
        }
        .buttonStyle(PlainButtonStyle())
        // Publish this view's center for line drawing
        .anchorPreference(key: NodeCenterKey.self, value: .center) { [node.id: $0] }
    }
}

struct ContentView: View {
    // Puzzle data based on the diagram
    @State private var nodes: [Node] = [
        Node(value: 20, row: 0, col: 2), // Level 1
        
        Node(value: 14, row: 1, col: 1), // Level 2
        Node(value: nil, row: 1, col: 3),
        
        Node(value: nil, row: 2, col: 0), // Level 3
        Node(value: 4, row: 2, col: 2),
        Node(value: nil, row: 2, col: 4),
        
        Node(value: nil, row: 3, col: 1), // Level 4
        Node(value: nil, row: 3, col: 3),
        
        Node(value: nil, row: 4, col: 2), // Level 5
    ]
    
    @State private var selectedNodeId: UUID?
    @State private var inputNumber = ""
    @State private var validationMessage = ""
    @FocusState private var isInputFocused: Bool
    
    // Edges connect by node IDs
    private var edges: [Edge] {
        // Build a row/col lookup of node IDs
        var table = Array(repeating: Array(repeating: UUID?.none, count: 5), count: 5)
        for n in nodes { table[n.row][n.col] = n.id }
        
        func id(_ r: Int, _ c: Int) -> UUID { table[r][c]! }
        
        return [
            // Level 1 to Level 2: 20 splits into 14 and ?
            Edge(from: id(0,2), to: id(1,1)), // 20 -> 14
            Edge(from: id(0,2), to: id(1,3)), // 20 -> ?
            
            // Level 2 to Level 3: Each Level 2 circle splits into Level 3 circles
            Edge(from: id(1,1), to: id(2,0)), // 14 -> ? (left)
            Edge(from: id(1,1), to: id(2,2)), // 14 -> 4 (middle)
            Edge(from: id(1,3), to: id(2,2)), // ? -> 4 (middle)
            Edge(from: id(1,3), to: id(2,4)), // ? -> ? (right)
            
            // Level 3 to Level 4: Each Level 3 circle connects to Level 4 circles
            Edge(from: id(2,0), to: id(3,1)), // ? -> ? (left)
            Edge(from: id(2,2), to: id(3,1)), // 4 -> ? (left)
            Edge(from: id(2,2), to: id(3,3)), // 4 -> ? (right)
            Edge(from: id(2,4), to: id(3,3)), // ? -> ? (right)
            
            // Level 4 to Level 5: Both Level 4 circles converge to Level 5
            Edge(from: id(3,1), to: id(4,2)), // ? -> ?
            Edge(from: id(3,3), to: id(4,2)), // ? -> ?
        ]
    }
    
    private var idAt: [[UUID?]] {
        var table = Array(repeating: Array(repeating: UUID?.none, count: 5), count: 5)
        for n in nodes { table[n.row][n.col] = n.id }
        return table
    }
    
    // Validation logic - each row should sum to target number (20)
    private func validatePuzzle() -> String {
        let targetNumber = 20
        
        // Check Level 1: Single circle should equal target
        if let level1 = nodes.first(where: { $0.row == 0 })?.value {
            if level1 != targetNumber {
                return "Level 1: \(level1) ≠ \(targetNumber)"
            }
        } else {
            return "Level 1: Missing number"
        }
        
        // Check Level 2: Two circles should sum to target
        let level2Nodes = nodes.filter { $0.row == 1 }
        if let level2Left = level2Nodes.first(where: { $0.col == 1 })?.value,
           let level2Right = level2Nodes.first(where: { $0.col == 3 })?.value {
            let sum = level2Left + level2Right
            if sum != targetNumber {
                return "Level 2: \(level2Left) + \(level2Right) = \(sum) ≠ \(targetNumber)"
            }
        } else {
            return "Level 2: Missing numbers"
        }
        
        // Check Level 3: Three circles should sum to target
        let level3Nodes = nodes.filter { $0.row == 2 }
        if let level3Left = level3Nodes.first(where: { $0.col == 0 })?.value,
           let level3Middle = level3Nodes.first(where: { $0.col == 2 })?.value,
           let level3Right = level3Nodes.first(where: { $0.col == 4 })?.value {
            let sum = level3Left + level3Middle + level3Right
            if sum != targetNumber {
                return "Level 3: \(level3Left) + \(level3Middle) + \(level3Right) = \(sum) ≠ \(targetNumber)"
            }
        } else {
            return "Level 3: Missing numbers"
        }
        
        // Check Level 4: Two circles should sum to target
        let level4Nodes = nodes.filter { $0.row == 3 }
        if let level4Left = level4Nodes.first(where: { $0.col == 1 })?.value,
           let level4Right = level4Nodes.first(where: { $0.col == 3 })?.value {
            let sum = level4Left + level4Right
            if sum != targetNumber {
                return "Level 4: \(level4Left) + \(level4Right) = \(sum) ≠ \(targetNumber)"
            }
        } else {
            return "Level 4: Missing numbers"
        }
        
        // Check Level 5: Single circle should equal target
        if let level5 = nodes.first(where: { $0.row == 4 })?.value {
            if level5 != targetNumber {
                return "Level 5: \(level5) ≠ \(targetNumber)"
            }
        } else {
            return "Level 5: Missing number"
        }
        
        return "Puzzle is valid! All rows sum to \(targetNumber) 🎉"
    }
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Math Puzzle")
                .font(.largeTitle)
                .fontWeight(.bold)
                .padding(.top)
            
            Text("Fill in the empty circles so each row adds up to 20")
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            
            Text("Arrows show relationships: 1→1 (same), 1→2 (split), 2→1 (add)")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            
            // Hidden TextField to trigger native keyboard
            TextField("", text: $inputNumber)
                .keyboardType(.numberPad)
                .textContentType(.none)
                .focused($isInputFocused)
                .opacity(0)
                .frame(height: 0)
                .onChange(of: inputNumber) { newValue in
                    // Apply number immediately when user types
                    if let nodeId = selectedNodeId,
                       let number = Int(newValue),
                       !newValue.isEmpty {
                        if let index = nodes.firstIndex(where: { $0.id == nodeId }) {
                            nodes[index].value = number
                            validationMessage = "" // Clear validation message
                        }
                    }
                }
                .toolbar {
                    ToolbarItemGroup(placement: .keyboard) {
                        Spacer()
                        Button("Done") {
                            // Just dismiss the keyboard, number already applied
                            selectedNodeId = nil
                            inputNumber = ""
                            isInputFocused = false
                        }
                    }
                }
            
            // Puzzle layout with Grid and Canvas arrows
            ZStack {
                // Grid keeps everything aligned & centered
                Grid(horizontalSpacing: 20, verticalSpacing: 24) {
                    ForEach(0..<5, id: \.self) { r in
                        GridRow {
                            ForEach(0..<5, id: \.self) { c in
                                if let id = idAt[r][c],
                                   let node = nodes.first(where: { $0.id == id }) {
                                    NodeView(
                                        node: node,
                                        isSelected: selectedNodeId == node.id,
                                        onTap: {
                                            selectedNodeId = node.id
                                            inputNumber = ""
                                            isInputFocused = true
                                        }
                                    )
                                } else {
                                    Color.clear.frame(width: 50, height: 50)
                                }
                            }
                        }
                    }
                }
            }
            // Draw arrows using the collected anchors
            .overlayPreferenceValue(NodeCenterKey.self) { centers in
                GeometryReader { proxy in
                    Canvas { ctx, _ in
                        for e in edges {
                            if let a = centers[e.from], let b = centers[e.to] {
                                let p0 = proxy[a]
                                let p1 = proxy[b]
                                drawArrow(from: p0, to: p1, in: &ctx)
                            }
                        }
                    }
                    .allowsHitTesting(false)
                }
            }
            .padding(24)
            .frame(height: 400)
            
            // Validation section
            VStack(spacing: 10) {
                Button("Check Puzzle") {
                    validationMessage = validatePuzzle()
                }
                .buttonStyle(.borderedProminent)
                .padding()
                
                if !validationMessage.isEmpty {
                    Text(validationMessage)
                        .font(.subheadline)
                        .foregroundColor(validationMessage.contains("🎉") ? .green : .red)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
            }
            
            Spacer()
        }
    }
    
    // MARK: - Arrow painter
    
    private func drawArrow(from start: CGPoint, to end: CGPoint, in ctx: inout GraphicsContext) {
        // Shorten the line so it meets the circle border (radius ~25)
        let r: CGFloat = 25
        let v = CGVector(dx: end.x - start.x, dy: end.y - start.y)
        let len = max(1, hypot(v.dx, v.dy))
        let dir = CGVector(dx: v.dx/len, dy: v.dy/len)
        let p0 = CGPoint(x: start.x + dir.dx * r, y: start.y + dir.dy * r)
        let p1 = CGPoint(x: end.x - dir.dx * r, y: end.y - dir.dy * r)

        var path = Path()
        path.move(to: p0)
        path.addLine(to: p1)
        ctx.stroke(path, with: .color(.green), style: StrokeStyle(lineWidth: 3, lineCap: .round))

        // Arrowhead
        let headLen: CGFloat = 10
        let headW: CGFloat = 6
        let left = CGPoint(
            x: p1.x - dir.dx * headLen + (-dir.dy) * headW,
            y: p1.y - dir.dy * headLen + ( dir.dx) * headW
        )
        let right = CGPoint(
            x: p1.x - dir.dx * headLen - (-dir.dy) * headW,
            y: p1.y - dir.dy * headLen - ( dir.dx) * headW
        )
        var head = Path()
        head.move(to: p1)
        head.addLine(to: left)
        head.move(to: p1)
        head.addLine(to: right)
        ctx.stroke(head, with: .color(.green), style: StrokeStyle(lineWidth: 3, lineCap: .round))
    }
}

#Preview {
    ContentView()
}
