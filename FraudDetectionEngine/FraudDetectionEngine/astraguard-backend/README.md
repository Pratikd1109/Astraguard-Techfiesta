#  <h1> AstraGuard - AI Powered Fraud Detection System </h1>

  Team - Vajra Dominators (Techfiesta International Hackaton Project)
  <ul>
    <li>   Backend - Tanishq Kathar  </li>
     <li>   Frontend App - Kartik Mahanor & Harsh Kathar  </li>
     <li>   Ai Agents - Pratik Dhaktode </li>
     <li>   ML Engine - Yash Bhavsar , Suhani Bighane  </li>
  </ul>

 
  

##  Overview
AstraGuard is a real-time fraud detection engine built using Spring Boot, PostgreSQL, Redis, Kafka and an Adaptive ML model.
UPI App -> Spring Backend(this) -> ML Engine 

It detects:
- Velocity fraud
- Impossible travel fraud
- Geo-location anomalies
- Behavioral deviations
- High-risk transactions

---

##  Tech Stack

Backend: Spring Boot  
Database: PostgreSQL , MongoDb
Cache: Redis  
Messaging: Kafka  
ML Engine: Python (Isolation Forest & XGBoost)  
Architecture: Microservice-based  

---

##  Key Features

✔ Real-time transaction scoring  
✔ Redis-backed feature retrieval  
✔ Adaptive learning with analyst feedback  
✔ Shadow model deployment  
✔ Kafka-based fraud event streaming  
✔ Human-in-loop feedback learning  

---

##  Architecture Flow

1. Transaction Request
2. Feature Assembler
3. Redis Cache Lookup
4. Rule Engine Check
5. ML Model Scoring
6. Risk Aggregation
7. Decision Engine
8. Kafka Fraud Event Publish
9. Analyst Feedback Loop
10. Adaptive Model Retraining

---

##  Why This Project is Strong

- Production-grade backend architecture
- Real-time fraud scoring
- ML + Rule Engine hybrid
- Distributed caching with Redis
- Event-driven architecture
- Feedback-based adaptive learning

---

## How to run this Backend 

 - Start the Docker
 - Tanishq Laptop :
 - Go to  C:Desktop/kafka-setup on PowerShell - run this command - docker compose up -d
 - Start the Spring boot backend 
 - Done

   ---
