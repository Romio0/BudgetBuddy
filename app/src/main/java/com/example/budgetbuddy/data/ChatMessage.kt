package com.example.budgetbuddy.data

import androidx.room.Entity
import androidx.room.PrimaryKey

@Entity(tableName = "chat_messages")
data class ChatMessage(

    @PrimaryKey(autoGenerate = true)
    val id: Int = 0,

    val role: String,

    val displayText: String,

    val contentJson: String,

    val timestamp: Long = System.currentTimeMillis()
)