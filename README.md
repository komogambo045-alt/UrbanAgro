UrbanAgro is a decentralized urban agriculture management system built on the Stacks blockchain using Clarity smart contracts. It enables communities to manage urban farming plots, track crop growth, coordinate resources, and build a sustainable local food network.

## Features

### 🌱 Plot Management
- Register and manage urban farming plots
- Track plot ownership and management rights
- Monitor plot status and productivity

### 🌾 Crop Tracking
- Plant and harvest crop records on-chain
- Track crop types, planting dates, and expected harvest
- Monitor crop health and growth stages

### 👥 Community Coordination
- Community member registration and roles
- Resource sharing and coordination
- Harvest distribution tracking

### 📊 Performance Analytics
- Track plot productivity scores
- Monitor community participation
- Generate farming statistics

## Smart Contract Architecture

The UrbanAgro system consists of a single main contract:

- **urban-agro.clar**: Core farming network management contract

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Git

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd UrbanAgro
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

## Contract Functions

### Plot Management
- `register-plot`: Register a new farming plot
- `update-plot-status`: Update plot status and information
- `get-plot-info`: Retrieve plot information

### Crop Management
- `plant-crop`: Record new crop planting
- `update-crop-status`: Update crop growth stage
- `harvest-crop`: Record crop harvest

### Community Features
- `register-member`: Join the farming community
- `update-member-role`: Update member permissions
- `share-resource`: Coordinate resource sharing

### Analytics
- `get-plot-productivity`: Calculate plot productivity score
- `get-community-stats`: Get community-wide statistics

## Data Structures

### Plot
- Plot ID, owner, location coordinates
- Size, soil type, irrigation status
- Current crops, productivity score

### Crop
- Crop type, planting date, expected harvest
- Current growth stage, health status
- Actual harvest date and yield

### Member
- Principal address, role, join date
- Managed plots, participation score
- Resource contributions

## Usage Examples

```clarity
;; Register a new plot
(contract-call? .urban-agro register-plot 
  u100     ;; plot-id
  "Community Garden A"  ;; name
  u50      ;; size-sqm
  "loam"   ;; soil-type
)

;; Plant a crop
(contract-call? .urban-agro plant-crop
  u100     ;; plot-id  
  "tomatoes"  ;; crop-type
  u30      ;; expected-days-to-harvest
)

;; Record harvest
(contract-call? .urban-agro harvest-crop
  u100     ;; plot-id
  u1       ;; crop-id
  u150     ;; yield-kg
)
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request

## License

This project is licensed under the MIT License.

## Contact

For questions and support, please open an issue on GitHub.