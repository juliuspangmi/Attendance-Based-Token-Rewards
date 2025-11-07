# 🎯 Attendance-Based Token Rewards

A Clarity smart contract that tracks attendance for in-person or online events and rewards users with tokens for consistent participation.

## 🚀 Features

- 📅 **Event Creation**: Create events with customizable reward parameters
- ✅ **Attendance Tracking**: Check-in to events and earn tokens
- 🔥 **Streak Bonuses**: Get extra rewards for consecutive event attendance
- 💰 **Token System**: Fungible tokens distributed as rewards
- 📊 **User Statistics**: Track attendance history and streaks
- 🔄 **Token Transfers**: Transfer earned tokens between users

## 🏗️ Contract Architecture

The contract manages three main data structures:
- **Events**: Store event metadata, duration, and reward parameters
- **Attendance**: Track individual attendance records and streaks
- **User Stats**: Maintain user-level statistics and rewards

## 📋 Functions

### 🔧 Public Functions

#### `create-event`
Creates a new event with specified parameters.
```clarity
(create-event "Workshop" "Blockchain development workshop" u1000 u50 u25)
```
- **Parameters**: name, description, duration-blocks, reward-per-attendance, bonus-streak-reward
- **Returns**: Event ID

#### `attend-event`
Check-in to an active event and earn tokens.
```clarity
(attend-event u1)
```
- **Parameters**: event-id
- **Returns**: Total reward earned
- **Bonus**: 3+ consecutive events trigger streak bonus

#### `end-event`
Manually end an event (creator only).
```clarity
(end-event u1)
```

#### `transfer-tokens`
Transfer tokens to another user.
```clarity
(transfer-tokens u100 'SP1ABCD...)
```

### 🔍 Read-Only Functions

#### `get-event`
Retrieve event details by ID.
```clarity
(get-event u1)
```

#### `get-user-stats`
Get user attendance statistics.
```clarity
(get-user-stats 'SP1ABCD...)
```

#### `get-user-balance`
Check user's token balance.
```clarity
(get-user-balance 'SP1ABCD...)
```

#### `has-attended`
Check if user attended specific event.
```clarity
(has-attended u1 'SP1ABCD...)
```

## 🎮 Usage Example

### Creating an Event
```clarity
;; Create a workshop event lasting 1000 blocks with 50 tokens per attendance
(create-event "Blockchain Workshop" "Learn smart contract development" u1000 u50 u25)
```

### Attending Events
```clarity
;; Attend event #1 (first time - no streak bonus)
(attend-event u1) ;; Returns: u50 tokens

;; Attend event #2 (second consecutive event - no bonus yet)
(attend-event u2) ;; Returns: u50 tokens

;; Attend event #3 (third consecutive event - streak bonus activated!)
(attend-event u3) ;; Returns: u75 tokens (50 + 25 bonus)
```

### Checking Statistics
```clarity
;; View user statistics
(get-user-stats 'SP1ABCD...)
;; Returns: { total-attended: u3, current-streak: u3, longest-streak: u3, total-rewards: u175, last-attended-event: u3 }

;; Check token balance
(get-user-balance 'SP1ABCD...)
;; Returns: u175
```

## 💡 Key Features

### 🔥 Streak System
- **Minimum Streak**: 3 consecutive events
- **Bonus Calculation**: Base reward + streak bonus
- **Streak Tracking**: Automatic streak counting and reset

### 🛡️ Security Features
- **Duplicate Prevention**: Cannot attend same event twice
- **Time Validation**: Events have start/end blocks
- **Creator Permissions**: Only event creators can end events
- **Balance Checks**: Transfer validation

### 📊 Event Management
- **Active Status**: Events can be manually ended
- **Attendance Counting**: Real-time attendee tracking
- **Flexible Duration**: Customizable event length in blocks

## 🚀 Deployment

### Prerequisites
- Clarinet installed
- Stacks testnet/mainnet access

### Setup
1. Clone the repository
2. Install dependencies: `npm install`
3. Deploy contract: `clarinet deploy`

### Testing
```bash
clarinet test
```

## 📈 Token Economics

- **Base Reward**: Set per event by creator
- **Streak Bonus**: Additional reward for 3+ consecutive events
- **Supply**: No maximum supply - minted on attendance
- **Transfer**: Tokens are transferable between users

## 🔗 Integration

The contract can be integrated into:
- 🌐 **Web Applications**: Frontend attendance tracking
- 📱 **Mobile Apps**: QR code check-ins
- 🤖 **Discord Bots**: Community event management
- 📊 **Analytics Tools**: Attendance reporting

## 📄 License

MIT License - feel free to use and modify!

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Submit a pull request

---

**Built with 💜 using Clarity and Stacks blockchain**
