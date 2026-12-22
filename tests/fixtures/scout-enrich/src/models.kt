package com.example.repo

interface Repository<T> {
    fun findById(id: Long): T?
    fun save(entity: T): T
}

class UserRepository(private val db: Database) : Repository<User> {
    override fun findById(id: Long): User? {
        return db.query("SELECT * FROM users WHERE id = ?", id)
    }

    override fun save(entity: User): User {
        db.execute("INSERT INTO users VALUES (?)", entity)
        return entity
    }

    fun findByEmail(email: String): User? {
        return db.query("SELECT * FROM users WHERE email = ?", email)
    }
}

object UserCache {
    private val cache = mutableMapOf<Long, User>()

    fun get(id: Long): User? = cache[id]

    fun put(user: User) {
        cache[user.id] = user
    }
}
