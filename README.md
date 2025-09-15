# EduChai

> A decentralized educational content marketplace built on Stacks blockchain, empowering instructors and learners worldwide.

## Overview

EduChain is a revolutionary Web3 platform that connects educators and students in a trustless, decentralized environment. Built with Clarity smart contracts on the Stacks blockchain, it enables instructors to monetize their educational content while providing students with verifiable, blockchain-secured access to quality learning materials.

## Key Features

### For Instructors
- **Content Monetization**: Set your own pricing for courses and educational materials
- **Decentralized Storage**: Course materials stored on IPFS with blockchain verification
- **Revenue Control**: Direct payments with transparent fee structure (2.5% platform fee)
- **Course Management**: Full control over course availability and updates
- **Student Analytics**: Track enrollments, ratings, and feedback

### For Students
- **Transparent Pricing**: Clear enrollment fees with no hidden costs
- **Lifetime Access**: Optional permanent access to purchased courses
- **Secure Payments**: sBTC-based transactions with cryptographic security
- **Rating System**: Provide feedback and rate courses to help other learners
- **Decentralized Access**: True ownership of your educational content access

### For the Platform
- **Smart Contract Governance**: Automated fee collection and distribution
- **Emergency Controls**: Admin functions for content moderation
- **Activity Logging**: Complete audit trail of all platform activities
- **Scalable Architecture**: Built for growth with modular contract design

## Technical Stack

- **Smart Contract Language**: Clarity
- **Blockchain**: Stacks
- **Payment Token**: sBTC
- **Storage**: IPFS (for course materials)
- **Architecture**: Modular smart contract system

## Course Types Supported

1. **Tutorial** - Step-by-step learning guides
2. **Workshop** - Interactive learning sessions
3. **Lecture** - Traditional educational presentations
4. **Masterclass** - Expert-level specialized content
5. **Certification** - Accredited learning programs
6. **Bootcamp** - Intensive skill-building programs

## Smart Contract Functions

### Core Functions

#### For Instructors
```clarity
;; Create a new course
(create-course title description course-type fee materials-hash preview-hash tags duration)

;; Update existing course
(update-course course-id title description fee tags is-available)

;; Manage course availability
(deactivate-course course-id)
(reactivate-course course-id)
```

#### For Students
```clarity
;; Enroll in a course
(enroll-in-course course-id)

;; Rate and review courses
(rate-course course-id rating feedback)

;; Check enrollment status
(is-student-enrolled course-id student)
```

#### Read-Only Functions
```clarity
;; Get course details
(get-course-details course-id)

;; Check enrollment
(get-student-enrollment course-id student)

;; Platform statistics
(get-total-courses-count)
(get-marketplace-fee-rate)
```

## Fee Structure

- **Marketplace Fee**: 2.5% of enrollment fees
- **Minimum Course Price**: 0.00001 sBTC
- **Maximum Course Price**: 1000 sBTC
- **Platform Fee Cap**: 10% (configurable by admin)

## Getting Started

### Prerequisites
- Stacks wallet with sBTC tokens
- Access to Stacks blockchain testnet/mainnet

### For Instructors
1. Connect your Stacks wallet
2. Create your first course using `create-course`
3. Upload materials to IPFS and use the hash
4. Set your pricing and course details
5. Students can now enroll!

### For Students
1. Connect your Stacks wallet with sBTC
2. Browse available courses
3. Enroll using `enroll-in-course`
4. Access materials via IPFS hash
5. Rate and review after completion

## Security Features

- **Access Control**: Multi-layered permission system
- **Payment Security**: Direct sBTC transfers with automatic fee calculation
- **Content Verification**: IPFS hashes ensure content integrity
- **Emergency Controls**: Admin functions for platform security
- **Audit Trail**: Complete activity logging for transparency

## Data Structures

### Course Record
```clarity
{
  instructor: principal,
  course-title: string,
  course-description: string,
  course-type: uint,
  enrollment-fee: uint,
  course-materials-hash: string,
  preview-materials-hash: optional string,
  course-tags: list,
  timestamps: uint,
  availability: bool,
  statistics: enrollment/revenue data,
  ratings: aggregated feedback
}
```

### Student Enrollment
```clarity
{
  enrolled-at: uint,
  enrollment-expires: optional uint,
  student-rating: optional uint
}
```

## Future Roadmap

- **Instructor Registry Integration**: Enhanced verification system
- **Payment Gateway Expansion**: Multiple token support
- **Advanced Analytics**: Detailed performance metrics
- **NFT Certificates**: Blockchain-verified completion certificates
- **DAO Governance**: Community-driven platform decisions
- **Mobile SDK**: Native mobile application support

## Contributing

We welcome contributions from the community! Whether you're interested in:
- Smart contract improvements
- Frontend development
- Documentation
- Testing and QA
- Community building

Please check our contributing guidelines and open issues.