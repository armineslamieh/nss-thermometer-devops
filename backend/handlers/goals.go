package handlers

import (
	"backend/database"
	"backend/models"
	"github.com/gin-gonic/gin"
	"log"
	"net/http"
)

// GET /api/goals
func GetGoals(c *gin.Context) {
	var goals []models.Goal

	// Fetch goals ordered by target percentage
	if err := database.DB.Order("target_percentage").Find(&goals).Error; err != nil {
		c.JSON(http.StatusInternalServerError,
			models.NewErrorResponse("Unknown server error while fetching goals"))
		return
	}

//     // only for testing that after automatic deployment, something changes in the response.
//     if len(goals) == 0 {
//         c.JSON(http.StatusOK, gin.H{
//             "message": "pipeline test working",
//             "data": goals,
//         })
//         return
//     }

	c.JSON(http.StatusOK, goals)
}

// POST /api/goals
func AddGoal(c *gin.Context) {
	var goal models.Goal

	// Try to bind the JSON body to the Goal struct
	if err := c.ShouldBindJSON(&goal); err != nil {
		c.JSON(http.StatusBadRequest, models.NewErrorResponse("Invalid JSON"))
		return
	}

	if goal.Name == "" {
		c.JSON(http.StatusBadRequest, models.NewErrorResponse("Goal name is required"))
		return
	}

	if goal.TargetPercentage < 0 || goal.TargetPercentage > 100 {
		c.JSON(http.StatusBadRequest, models.NewErrorResponse("Target percentage must be between 0 and 100"))
		return
	}

	// INTENTIONAL VULNERABILITY: raw SQL string concatenation. THIS IS SOMETHING YOU HAVE TO FIX!!!
	//     query := "INSERT INTO goals (name, target_percentage) VALUES ('" +
	//         goal.Name + "', " + strconv.Itoa(goal.TargetPercentage) + ")"
	//
	//     if _, err := database.SQLDB.Exec(query); err != nil {
	//         log.Printf("DB ERROR: %v\nQuery: %s\n", err, query)
	//         c.JSON(http.StatusInternalServerError, models.NewErrorResponse("Database error"))
	//         return
	//     }

	if err := database.DB.Create(&goal).Error; err != nil {
		log.Printf("DB ERROR: %v\n", err)
		c.JSON(http.StatusInternalServerError, models.NewErrorResponse("Database error"))
		return
	}
	c.JSON(http.StatusCreated, goal)
}
