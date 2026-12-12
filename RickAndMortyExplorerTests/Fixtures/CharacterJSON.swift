import Foundation

enum CharacterJSON {
    static let pageWithNext = Data("""
    {
      "info": {
        "count": 826,
        "pages": 42,
        "next": "https://rickandmortyapi.com/api/character?page=2",
        "prev": null
      },
      "results": [
        {
          "id": 1,
          "name": "Rick Sanchez",
          "status": "Alive",
          "species": "Human",
          "type": "",
          "gender": "Male",
          "origin": { "name": "Earth (C-137)", "url": "https://rickandmortyapi.com/api/location/1" },
          "location": { "name": "Citadel of Ricks", "url": "https://rickandmortyapi.com/api/location/3" },
          "image": "https://rickandmortyapi.com/api/character/avatar/1.jpeg",
          "episode": [
            "https://rickandmortyapi.com/api/episode/1",
            "https://rickandmortyapi.com/api/episode/2"
          ],
          "url": "https://rickandmortyapi.com/api/character/1",
          "created": "2017-11-04T18:48:46.250Z"
        },
        {
          "id": 6,
          "name": "Abadango Cluster Princess",
          "status": "unknown",
          "species": "Alien",
          "type": "",
          "gender": "Genderless",
          "origin": { "name": "Abadango", "url": "https://rickandmortyapi.com/api/location/2" },
          "location": { "name": "Abadango", "url": "https://rickandmortyapi.com/api/location/2" },
          "image": "https://rickandmortyapi.com/api/character/avatar/6.jpeg",
          "episode": ["https://rickandmortyapi.com/api/episode/27"],
          "url": "https://rickandmortyapi.com/api/character/6",
          "created": "2017-11-04T19:50:28.250Z"
        }
      ]
    }
    """.utf8)

    static let lastPage = Data("""
    {
      "info": { "count": 1, "pages": 1, "next": null, "prev": null },
      "results": []
    }
    """.utf8)
}
